import Foundation
import OffloadCore

/// Every way one call can fail, each with one calm state the UI shows. Nothing here is "an error"
/// to the user: the words are either held for later or stay on the stage.
public enum InterpretFailure: Error, Hashable, Codable, Sendable {
    /// No key entered yet.
    case noKey
    /// No network, or the host could not be reached.
    case offline
    /// The request or the server ran out of time.
    case timeout
    /// 401 / 403: the key was not accepted.
    case keyRejected
    /// 402, or a spend limit / spend cap reached.
    case spendLimit
    /// 429.
    case rateLimited(retryAfter: TimeInterval?)
    /// 529.
    case overloaded
    /// 500 and above (except 529), and errors that carry no status.
    case server(status: Int)
    /// Any other 4xx: the request itself was wrong (a bug on our side).
    case badRequest(status: Int, type: String?)
    /// `stop_reason: "refusal"`.
    case refusal
    /// `stop_reason: "max_tokens"`: the answer was cut off.
    case truncated
    /// The answer could not be read as operations.
    case malformed(String)

    public enum Policy: Hashable, Sendable {
        /// Keep the transcript in the offline queue and place it later.
        case hold
        /// Keep the words on the stage so he can say it again or edit it.
        case keepOnStage
    }

    public var policy: Policy {
        switch self {
        case .noKey, .offline, .timeout, .keyRejected, .spendLimit, .rateLimited, .overloaded, .server: return .hold
        case .badRequest, .refusal, .truncated, .malformed: return .keepOnStage
        }
    }
}

/// What a successful call understood: operations (with `say` and `unclear` among them) and the
/// ops that failed to decode, which are skipped.
public struct Understanding: Hashable, Sendable {
    public enum Route: String, Hashable, Sendable {
        /// Apply the ops (still through the effect gate).
        case place
        /// A question, a plan or a re-plan: the ops are dropped and the assistant takes the utterance.
        case assistant
    }

    public var ops: [Op]
    public var rejected: [Int: DecodeError]
    public var requestID: String?
    /// An answer without a route (older saved answers) is `place`.
    public var route: Route = .place
    /// The model's reason, for tests and logs; never branched on.
    public var why: String?

    public init(ops: [Op], rejected: [Int: DecodeError], requestID: String? = nil, route: Route = .place, why: String? = nil) {
        self.ops = ops
        self.rejected = rejected
        self.requestID = requestID
        self.route = route
        self.why = why
    }

    public var say: String? {
        for op in ops { if case .say(let s) = op.action { return s } }
        return nil
    }
}

public struct InterpretResult: Hashable, Sendable {
    public var outcome: Result<Understanding, InterpretFailure>
    /// Billed tokens, when an answer came back (also for a refusal or a cut-off answer).
    public var usage: Usage?

    public init(_ outcome: Result<Understanding, InterpretFailure>, usage: Usage? = nil) {
        self.outcome = outcome
        self.usage = usage
    }
}

public enum KeyCheck: Hashable, Sendable {
    case valid
    case failed(InterpretFailure)
}

/// The model of each path, in one place. Both default to Claude Haiku 5.5 (the owner's choice: speed
/// and cost); a stronger model can be switched in per path for comparison.
public struct ModelConfig: Hashable, Sendable {
    public struct Model: Hashable, Sendable {
        public var id: String
        public var effort: String
        /// Thinking is on by default on Haiku 5.5 and counts toward this cap; low effort keeps it short.
        public var maxTokens: Int
        public var pricing: Pricing

        public init(id: String, effort: String = "low", maxTokens: Int = 4096, pricing: Pricing) {
            self.id = id
            self.effort = effort
            self.maxTokens = maxTokens
            self.pricing = pricing
        }

        public static let haiku = Model(id: "claude-haiku-5-5", pricing: .haiku)
        /// For comparison only, not the default.
        public static let sonnet = Model(id: "claude-sonnet-5-5", pricing: .sonnet)
    }

    /// One structured-output call per utterance (capture, commands, the route).
    public var fast: Model
    /// The tool loop for questions and plans.
    public var assistant: Model

    /// While testing, both paths run on the stronger model (decision log §53): right first, cheaper later.
    public static let testing = ModelConfig(fast: .sonnet, assistant: Model(id: Model.sonnet.id, effort: "medium", maxTokens: 8192, pricing: .sonnet))

    public init(fast: Model = ModelConfig.testing.fast, assistant: Model = ModelConfig.testing.assistant) {
        self.fast = fast
        self.assistant = assistant
    }
}

public struct InterpreterConfig: Hashable, Sendable {
    public var baseURL = URL(string: "https://api.anthropic.com")!
    public var models = ModelConfig()
    /// The API version header (platform.claude.com/docs, read 2026-11-29).
    public var apiVersion = "2026-10-21"
    public var timeout: TimeInterval = 90
    /// Off by default: the answer's shape is given in the system prompt and checked by the core's
    /// strict decoder. On, the schema is sent as a structured-output format; the API then compiles
    /// it to a grammar, and with 23 optional fields that step ran about 25 s and failed (live evals,
    /// 2026-11-29).
    public var structured = false
    public var model: String { models.fast.id }
    public var maxTokens: Int { models.fast.maxTokens }
    public var effort: String { models.fast.effort }
    /// The language `say`, questions and choices come back in.
    public var language: AppLanguage = .turkish

    public init(language: AppLanguage = .turkish) {
        self.language = language
    }
}

/// Builds the Messages API request, sends it through an injected transport and maps every answer to
/// operations or a typed failure. The key is passed in per call and never logged or stored here.
public struct Interpreter: Sendable {
    public var config: InterpreterConfig
    let transport: any Transport

    public init(transport: any Transport, config: InterpreterConfig = .init()) {
        self.transport = transport
        self.config = config
    }

    public func interpret(_ transcript: String, state: OffloadState, now: Now, key: String?) async -> InterpretResult {
        guard let key, !key.isEmpty else { return InterpretResult(.failure(.noKey)) }
        let request = Self.request(transcript: transcript, state: state, now: now, key: key, config: config)
        do {
            let response = try await transport.send(request)
            let first = Self.parse(response), firstResponseText = Self.text(of: response)
            // An answer the checks turned down goes back to the model once, with what was wrong, so
            // he never has to send the same words again himself (live test, 2026-11-30).
            guard case .failure(.malformed(let problem)) = first.outcome else { return first }
            return Self.parse(try await transport.send(Self.repair(request, answer: firstResponseText, problem: problem)))
        } catch {
            return InterpretResult(.failure(Self.map(error)))
        }
    }

    /// "Sına": one tiny call that costs no tokens (GET /v1/models/{model}).
    public func check(key: String) async -> KeyCheck {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .failed(.noKey) }
        let request = HTTPRequest(url: config.baseURL.appendingPathComponent("v1/models/\(config.model)"), method: "GET",
                                  headers: Self.headers(key: trimmed, config: config), body: nil, timeout: 15)
        do {
            let r = try await transport.send(request)
            if (200..<300).contains(r.status) { return .valid }
            return .failed(Self.failure(status: r.status, headers: r.headers, body: r.body))
        } catch {
            return .failed(Self.map(error))
        }
    }

    // MARK: - Request (pure)

    static func headers(key: String, config: InterpreterConfig) -> [String: String] {
        ["x-api-key": key, "anthropic-version": config.apiVersion, "content-type": "application/json"]
    }

    public static func body(transcript: String, state: OffloadState, now: Now, config: InterpreterConfig = .init()) -> JSONValue {
        .object([
            "model": .string(config.model),
            "max_tokens": .number(Double(config.maxTokens)),
            "system": .array([.object([
                "type": .string("text"),
                "text": .string(Prompt.system(config.language, schemaInPrompt: !config.structured)),
                "cache_control": .object(["type": .string("ephemeral")]),
            ])]),
            "messages": .array([.object([
                "role": .string("user"),
                "content": .string(Prompt.userMessage(transcript: transcript, state: state, now: now, language: config.language)),
            ])]),
            "output_config": .object(config.structured
                ? ["effort": .string(config.effort),
                   "format": .object(["type": .string("json_schema"), "schema": FastSchema.wire])]
                : ["effort": .string(config.effort)]),
        ])
    }

    public static func request(transcript: String, state: OffloadState, now: Now, key: String, config: InterpreterConfig = .init()) -> HTTPRequest {
        HTTPRequest(url: config.baseURL.appendingPathComponent("v1/messages"), method: "POST",
                    headers: headers(key: key, config: config),
                    body: encode(body(transcript: transcript, state: state, now: now, config: config)),
                    timeout: config.timeout)
    }

    /// The same request with the turned-down answer and what was wrong with it appended.
    static func repair(_ request: HTTPRequest, answer: String?, problem: String) -> HTTPRequest {
        guard let body = request.body, case .object(var o)? = JSONValue.parse(body), case .array(var messages)? = o["messages"] else { return request }
        if let answer, !answer.isEmpty { messages.append(.object(["role": .string("assistant"), "content": .string(answer)])) }
        else { messages.append(.object(["role": .string("assistant"), "content": .string("(no answer)")])) }
        messages.append(.object(["role": .string("user"), "content": .string(
            "The app could not use that answer: \(problem). Send the whole answer again as one JSON object that fits the schema. Each op carries only the fields listed for it in OPERATIONS; times are HH:MM; days are copied from the date table.")]))
        o["messages"] = .array(messages)
        var r = request
        r.body = encode(.object(o))
        return r
    }

    static func text(of r: HTTPResponse) -> String? {
        guard case .object(let root)? = JSONValue.parse(r.body), case .array(let blocks)? = root["content"] else { return nil }
        return blocks.lazy.compactMap { b -> String? in
            if case .object(let o) = b, o["type"] == .string("text"), case .string(let t)? = o["text"] { return t }
            return nil
        }.first
    }

    /// Sorted keys, so the same input always gives the same bytes (snapshot tests, prompt caching).
    public static func encode(_ v: JSONValue) -> Data {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return (try? e.encode(v)) ?? Data()
    }

    // MARK: - Response (pure)

    public static func parse(_ r: HTTPResponse) -> InterpretResult {
        guard (200..<300).contains(r.status) else {
            return InterpretResult(.failure(failure(status: r.status, headers: r.headers, body: r.body)))
        }
        guard case .object(let root)? = JSONValue.parse(r.body) else {
            return InterpretResult(.failure(.malformed("response is not a JSON object")))
        }
        let usage = Usage.from(root["usage"])
        let stop: String? = { if case .string(let s)? = root["stop_reason"] { return s } else { return nil } }()
        switch stop {
        case "refusal": return InterpretResult(.failure(.refusal), usage: usage)
        case "max_tokens": return InterpretResult(.failure(.truncated), usage: usage)
        default: break
        }
        // Thinking blocks may come first: read the first text block, by type, not by position.
        guard case .array(let blocks)? = root["content"],
              let text = blocks.lazy.compactMap({ b -> String? in
                  if case .object(let o) = b, o["type"] == .string("text"), case .string(let t)? = o["text"] { return t }
                  return nil
              }).first else {
            return InterpretResult(.failure(.malformed("no text block")), usage: usage)
        }
        // `route` and `why` belong to the fast path, not to the operations: read them, then decode the rest strictly.
        var route = Understanding.Route.place, why: String?
        var opsData = Data(jsonObject(in: text).utf8)
        if case .object(var o)? = JSONValue.parse(opsData) {
            if o["route"] == .string("assistant") { route = .assistant }
            if case .string(let w)? = o["why"] { why = w }
            o["route"] = nil
            o["why"] = nil
            opsData = encode(.object(o))
        }
        let batch: DecodedBatch
        do {
            batch = try OpDecoder.decode(normalized(opsData))
        } catch {
            return InterpretResult(.failure(.malformed("envelope: \(error)")), usage: usage)
        }
        if batch.ops.isEmpty, !batch.rejected.isEmpty, route == .place {
            return InterpretResult(.failure(.malformed("every op rejected: \(batch.rejected.sorted { $0.key < $1.key }.map { "op \($0.key): \($0.value)" }.joined(separator: "; "))")), usage: usage)
        }
        let id: String? = r.headers["request-id"]
        return InterpretResult(.success(Understanding(ops: batch.ops, rejected: batch.rejected, requestID: id, route: route, why: why)),
                               usage: usage)
    }

    /// The answer's JSON object without anything around it (a code fence, a stray sentence).
    static func jsonObject(in text: String) -> String {
        guard let a = text.firstIndex(of: "{"), let b = text.lastIndex(of: "}"), a < b else { return text }
        return String(text[a...b])
    }

    /// The schema allows null on a few fields (it is flat, shared by all ops). Outside `edit` a null
    /// means "not said", so it is dropped before the strict decoder sees it; in `edit` it still clears.
    static func normalized(_ data: Data) -> Data {
        guard case .object(var root)? = JSONValue.parse(data), case .array(let ops)? = root["ops"] else { return data }
        root["ops"] = .array(ops.map { op in
            guard case .object(var o) = op, o["op"] != .string("edit") else { return op }
            for (k, v) in o where v == .null { o[k] = nil }
            return .object(o)
        })
        return encode(.object(root))
    }

    static func failure(status: Int, headers: [String: String], body: Data) -> InterpretFailure {
        var type: String?, code: String?
        if case .object(let root)? = JSONValue.parse(body), case .object(let e)? = root["error"] {
            if case .string(let t)? = e["type"] { type = t }
            if case .object(let d)? = e["details"], case .string(let c)? = d["error_code"] { code = c }
        }
        if type == "timeout_error" { return .timeout }
        switch status {
        case 401, 403: return .keyRejected
        case 402: return .spendLimit
        case 429:
            if code == "enforced_spend_limit_reached" { return .spendLimit }
            return .rateLimited(retryAfter: headers["retry-after"].flatMap(TimeInterval.init))
        case 529: return .overloaded
        case 504: return .timeout
        case 500...: return .server(status: status)
        default: return .badRequest(status: status, type: type)
        }
    }

    static func map(_ error: Error) -> InterpretFailure {
        switch error as? TransportError {
        case .offline?: return .offline
        case .timeout?: return .timeout
        case .cancelled?: return .offline
        case .other?, nil: return .offline
        }
    }
}
