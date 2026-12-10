import Foundation
import OffloadCore

/// Every way one turn can fail, each with one calm state the UI shows. Nothing here is "an error"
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
    /// The answer could not be read as a message.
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

public enum KeyCheck: Hashable, Sendable {
    case valid
    case failed(InterpretFailure)
}

/// The agent's model, in one place. Sonnet 5.5 while testing (decision log §53, §54); Haiku 5.5 runs
/// in the same loop for comparison.
public struct ModelConfig: Hashable, Sendable {
    public struct Model: Hashable, Sendable {
        public var id: String
        public var effort: String
        /// Thinking is on by default and counts toward this cap. 4000: the evals of 2026-12-06 (73 cases x 3
        /// runs, thinking on) never came near it (the largest output of one request averaged 853 tokens, and no
        /// single request can have passed 2,558); only the tokens written are billed, and a runaway request now
        /// costs at most 4000 output tokens. Hitting it ends the turn as `.truncated` (kept on the stage).
        public var maxTokens: Int
        /// False sends `thinking: {type: disabled}` (accepted on Haiku 5.5 at effort high or below). A
        /// measurement switch for the speed ladder: true, the default, leaves the request as it was.
        public var thinking: Bool
        public var pricing: Pricing

        public init(id: String, effort: String = "medium", maxTokens: Int = 4000, thinking: Bool = true, pricing: Pricing) {
            self.id = id
            self.effort = effort
            self.thinking = thinking
            self.maxTokens = maxTokens
            self.pricing = pricing
        }

        public static let haiku = Model(id: "claude-haiku-5-5", pricing: .haiku)
        public static let sonnet = Model(id: "claude-sonnet-5-5", pricing: .sonnet)
    }

    /// The one model that takes every utterance.
    public var agent: Model

    /// The larger model the loop was first made right on; kept to measure against.
    public static let testing = ModelConfig(agent: .sonnet)
    /// Haiku 5.5: the model that ships (decision log 82): 73 of 75 cases at a twelfth of the cost.
    public static let haiku = ModelConfig(agent: .haiku)

    public init(agent: Model) { self.agent = agent }
    public init() { self = .haiku }
}

/// Where the agent's requests go, and what authenticates them. Both send the same request body over the
/// same `Transport`; only the base URL and one header differ. The relay's side: `RELAY_CONTRACT.md`.
public enum Connection: Hashable, Sendable {
    /// Straight to the API at `AgentConfig.baseURL`, with his own key in `x-api-key`.
    case direct
    /// Through Offload's relay at `baseURL`, with an opaque install token in `offload-install-token`.
    /// No key is on the device: the relay adds it.
    case relay(baseURL: URL)
}

public struct AgentConfig: Hashable, Sendable {
    /// The API, for `.direct`.
    public var baseURL = URL(string: "https://api.anthropic.com")!
    /// Direct by default.
    public var connection: Connection = .direct
    public var models = ModelConfig()
    /// The API version header (platform.claude.com/docs, read 2026-11-29).
    public var apiVersion = "2026-10-21"
    /// Per request.
    public var timeout: TimeInterval = 90
    /// Requests per turn; past it the agent gets one last request without tools to say where it stands.
    public var maxRounds = 8
    /// The language the agent's words come back in.
    public var language: AppLanguage = .turkish
    /// Stage 1 of the speed study, off until it is verified live: requests are streamed, the first tool's
    /// name is told at once (`Agent.firstToolSeen`), and the turn is still applied once, at its end.
    public var streaming = false
    /// Off until the app schedules notifications: the bot is not told that the app reminds him, the tools
    /// offer no remind_minutes or remind_said, the view shows no remind_minutes, and a stray remind field
    /// is ignored. On: exactly the behaviour of decision log §74. The prompt version differs between the two.
    public var reminders = false
    /// A message of plain captures or changes that all went through ends the turn there
    /// (`Conversation.quietEnd`), saving the second request; the Session's summary line stands in. On since
    /// decision log 83 (Haiku, 75 x 3: requests per turn 1.41 to 1.10, turn p50 about 500 ms shorter).
    public var quietEnd = true
    /// A message whose one action was held for his yes ends the turn as a proposal of that draft
    /// (`Conversation.proposeHeld`), saving the request in which the model calls `propose` with the draft's
    /// id; the app's own line stands over the effect rows. Only when the rows show every reason for the
    /// yes. Off until it is measured live (`swift run Evals --propose-held`).
    public var proposeHeld = false
    /// The name he gave the bot, if any. It reaches the bot at the start of each conversation; the prompt
    /// already says what a name is for ("answer to it, never say it yourself").
    /// His choice "Az" under "Ne kadar konuşsun": the bot is told, at the start of each conversation, to keep
    /// to one short line and make no remarks of its own. False is the usual voice.
    public var saysLess = false
    public var botName: String?
    /// The bot's memory about him ("Bildiklerim", decision log §90). Off until it is verified live and the
    /// page exists: the request, the prompt and the tools are exactly what they are without it, and `keep`
    /// and `forget` are unknown tools. On: the first turn of a conversation carries what he let the bot keep
    /// (`Knows.block`), the prompt gains its memory section, and the two tools act on a working copy of the
    /// list. The prompt version differs between the two.
    public var memory = false
    /// Things said in order (decision log §93). Off until it is verified live and the home draws it: the
    /// request, the prompt and the tools are exactly what they are without it, the bot reads no `after`, and
    /// one it sends anyway is dropped. On: the prompt gains its order section, `add` and `edit` take `after`,
    /// and the view names what each thing comes after. The prompt version differs between the two.
    public var relations = false
    /// Speed ladder rung e, off until it is measured live: `Agent.warm` (called when he starts listening)
    /// sends one request that asks for no answer, so the tools and system prompt are in the prompt cache
    /// before his words arrive. Off: `warm` sends nothing and no request is noted. The real requests are
    /// the same bytes either way.
    public var warmCache = false
    /// One line, at most 40 characters; nil when nothing is left.
    var cleanBotName: String? {
        guard let n = botName?.split(whereSeparator: \.isNewline).first.map(String.init)?
            .trimmingCharacters(in: .whitespaces).prefix(40), !n.isEmpty else { return nil }
        return String(n)
    }

    public init(language: AppLanguage = .turkish, models: ModelConfig = .init()) {
        self.language = language
        self.models = models
    }
}

/// The name the app used before the agent.
public typealias InterpreterConfig = AgentConfig

/// One request and its answer, for the developer log. Bodies only: headers carry the key and are
/// never passed here.
public struct DeveloperLogEntry: Hashable, Codable, Sendable {
    /// The turn's utterance id ("held-12").
    public var turn: String
    /// 1 for the turn's first request.
    public var round: Int
    /// The request body as sent (JSON text).
    public var requestBody: String
    /// nil when no answer came back at all.
    public var status: Int?
    public var responseBody: String?
    /// The transport's failure, when there was no answer.
    public var transportError: String?
    /// From sending to the end of the answer.
    public var latencyMs: Int
    /// Streamed requests only: from sending to the first event, and to the turn's first tool name (nil
    /// when this request did not bring the turn's first tool call).
    public var firstEventMs: Int?
    public var firstToolMs: Int?
}

/// The turn's first tool call, known as soon as its block starts (streamed requests only). Nothing is
/// applied yet: the bot may react (placing, looking, asking); the turn still ends and applies as one step.
public struct ToolSeen: Hashable, Sendable {
    /// The turn's utterance id ("held-12"), as `Session.AssistCall.utterance`.
    public var turn: String
    /// The tool's name: "add", "move", "view", "ask", "say" and so on.
    public var name: String
    /// The request of the turn it came in (1 for the first).
    public var round: Int
}

/// One whole turn, self-contained, so it can be read later or run again on another model
/// (`Agent.replay`, `swift run Evals --replay`): his things at the start, his words, the conversation
/// as it was sent, every request and answer, every tool call with its result, and how his things stood
/// at the end. It holds his words and things in full: developer mode only, on the device, never in the repo.
public struct TurnBundle: Hashable, Codable, Sendable {
    public struct ToolCall: Hashable, Codable, Sendable {
        public var name: String
        public var input: JSONValue
        public var result: String
        public var isError: Bool
    }

    public var utterance: String
    public var words: String
    /// When the words were said: "YYYY-MM-DD" and "HH:MM".
    public var day: String
    public var time: String
    public var model: String
    public var effort: String
    public var promptVersion: String
    public var language: String
    public var startState: OffloadState
    /// The messages of the turn's first request: the conversation so far and his new message (with the view, when sent).
    public var messages: [JSONValue]
    public var requests: [DeveloperLogEntry]
    public var toolCalls: [ToolCall]
    /// What the tools applied, in order, and whether the turn first undid the one before it.
    public var applied: [Op]
    public var undid: Bool
    /// "reply", "ask", "proposal", or "failure:<code>".
    public var end: String
    public var finalWords: String?
    /// His things as the turn left them.
    public var endState: OffloadState
    public var usage: [Usage]
}

/// The result of one agent turn: the conversation as it now stands, how the turn ended, what it
/// applied (the Session applies the same operations to the real state as one undoable step), and
/// what every request cost.
public struct AssistResult: Hashable, Sendable {
    public var conversation: Conversation
    public var outcome: Result<TurnEnd, InterpretFailure>
    public var usage: [Usage]
    /// The operations the tools applied on the turn's working copy, dates already resolved, in order.
    public var applied: [Op]
    /// The turn undid the turn before it (the `undo` tool), before anything in `applied`.
    public var undid: Bool
    /// What the turn kept, corrected or forgot about him (`AgentConfig.memory`), in order. The Session applies
    /// the same changes to the real list, as part of the turn's one undoable step.
    public var kept: [Knows.Change]
    /// Tool error codes of the turn ("unknown_id", "similar_exists"), for the trace.
    public var toolErrors: [String]
    /// Tool name → calls, for the trace.
    public var tools: [String: Int]
    /// The model and effort the turn ran on, for the trace (nil when no request was made).
    public var model: String?
    public var effort: String?

    public init(conversation: Conversation, outcome: Result<TurnEnd, InterpretFailure>, usage: [Usage] = []) {
        self.conversation = conversation
        self.outcome = outcome
        self.usage = usage
        applied = conversation.applied
        undid = conversation.undid
        toolErrors = conversation.toolErrors
        tools = conversation.toolCounts
        kept = conversation.kept
    }
}

/// The one agent: a Messages API tool-use loop whose tools act on a working copy of his things
/// through the core's reducer. Requests are built by `body`, which is pure; the transport is injected.
/// The key is passed in per call and never logged or stored here.
public struct Agent: Sendable {
    public var config: AgentConfig
    let transport: any Transport
    /// Off unless set: receives every request body and response body as they happen (developer mode on the device).
    public var developerLog: (@Sendable (DeveloperLogEntry) -> Void)?
    /// Off unless set: receives one self-contained bundle per turn, also for a turn that failed.
    public var turnLog: (@Sendable (TurnBundle) -> Void)?
    /// Off unless set, and only with `AgentConfig.streaming`: told once per turn, the moment the first tool
    /// call's name is known. Called on the turn's task, not on the main actor.
    public var firstToolSeen: (@Sendable (ToolSeen) -> Void)?
    /// Reads his date words (Turkish with English words); its reading wins over the model's value.
    public var dates: any DateResolver = TableDateResolver(.mixed)
    /// When this process last sent each cached prefix (`Agent.warm`). Shared by default: the cache is the
    /// server's and outlives any one Agent value.
    public var warmth: CacheWarmth = .shared
    /// For the log's latencies only.
    public var clock: @Sendable () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }

    public init(transport: any Transport, config: AgentConfig = .init()) {
        self.transport = transport
        self.config = config
    }

    /// Runs one turn. On a failure nothing was applied and the caller keeps its own conversation,
    /// so the same words can run again later from the start. `key` is the connection's credential:
    /// his API key (`.direct`) or the install token (`.relay`).
    public func turn(_ call: Session.AssistCall, key: String?) async -> AssistResult {
        var conv = call.conversation
        guard let key, !key.isEmpty else { return AssistResult(conversation: conv, outcome: .failure(.noKey)) }
        conv.reminders = config.reminders; conv.quietEnd = config.quietEnd; conv.proposeHeld = config.proposeHeld; conv.botName = config.cleanBotName; conv.saysLess = config.saysLess; conv.memory = config.memory; conv.relations = config.relations
        conv.begin(call, language: config.language)
        return await run(conv, utterance: call.utterance, words: call.words, start: call.state, now: call.now, key: key)
    }

    /// Runs a logged turn again from its start (his things, the conversation as it was sent, his
    /// words), on this agent's model. Nothing outside the result changes. A turn that used `undo` or
    /// `apply` cannot be replayed faithfully: what they refer to is not in the bundle.
    public func replay(_ bundle: TurnBundle, key: String) async -> AssistResult {
        guard let day = Day(iso: bundle.day), let time = ClockTime(hhmm: bundle.time) else {
            return AssistResult(conversation: Conversation(id: "replay"), outcome: .failure(.malformed("bundle: bad day or time")))
        }
        var conv = Conversation(replaying: bundle)
        conv.reminders = config.reminders; conv.quietEnd = config.quietEnd; conv.proposeHeld = config.proposeHeld; conv.botName = config.cleanBotName; conv.saysLess = config.saysLess; conv.memory = config.memory; conv.relations = config.relations
        return await run(conv, utterance: bundle.utterance, words: bundle.words, start: bundle.startState, now: Now(day: day, time: time), key: key)
    }

    private func run(_ begun: Conversation, utterance: String, words: String, start: OffloadState, now: Now, key: String) async -> AssistResult {
        var conv = begun
        let sent = conv.messages
        var usage: [Usage] = []
        var entries: [DeveloperLogEntry] = []
        func finish(_ outcome: Result<TurnEnd, InterpretFailure>) -> AssistResult {
            var result = AssistResult(conversation: conv, outcome: outcome, usage: usage)
            result.model = config.models.agent.id
            result.effort = config.models.agent.effort
            if let turnLog {
                var end: String, final: String?
                switch outcome {
                case .success(.reply(let t)): end = "reply"; final = t
                case .success(.ask(let q, _)): end = "ask"; final = q
                case .success(.proposal(_, let l, _)): end = "proposal"; final = l
                case .failure(let f): end = "failure:" + TraceLog.code(f)
                }
                turnLog(TurnBundle(utterance: utterance, words: words, day: now.day.iso, time: now.time.hhmm, model: config.models.agent.id,
                                   effort: config.models.agent.effort, promptVersion: PromptVersions.agent(reminders: config.reminders, memory: config.memory, relations: config.relations), language: config.language.rawValue,
                                   startState: start, messages: sent, requests: entries, toolCalls: conv.toolCalls, applied: conv.applied,
                                   undid: conv.undid, end: end, finalWords: final, endState: conv.workingState, usage: usage))
            }
            return result
        }
        var round = 0
        var toldTool = false
        while true {
            round += 1
            let last = round > config.maxRounds
            if last { conv.closeTools() }
            let body = Self.encode(Self.body(conv, config: config, tools: !last))
            let request = HTTPRequest(url: Self.base(config).appendingPathComponent("v1/messages"), method: "POST",
                                      headers: Self.headers(key: key, config: config), body: body, timeout: config.timeout)
            let t0 = clock()
            // The wall clock, not `clock`: the cache's lifetime runs on while the device sleeps.
            let sentAt = Date()
            var entry = DeveloperLogEntry(turn: utterance, round: round, requestBody: String(decoding: body, as: UTF8.self), status: nil,
                                          responseBody: nil, transportError: nil, latencyMs: 0)
            let response: HTTPResponse
            if config.streaming {
                let got = await streamed(request) { name in
                    guard !toldTool else { return }
                    toldTool = true
                    entry.firstToolMs = Int((clock() - t0) * 1000)
                    firstToolSeen?(ToolSeen(turn: utterance, name: name, round: round))
                }
                entry.firstEventMs = got.firstEvent.map { Int(($0 - t0) * 1000) }
                switch got.result {
                case .success(let r): response = r
                case .failure(let f):
                    entry.status = got.status
                    entry.transportError = "stream: " + TraceLog.code(f)
                    entry.latencyMs = Int((clock() - t0) * 1000)
                    developerLog?(entry)
                    entries.append(entry)
                    return finish(.failure(f))
                }
            } else {
                do { response = try await transport.send(request) } catch {
                    entry.transportError = String(describing: error)
                    entry.latencyMs = Int((clock() - t0) * 1000)
                    developerLog?(entry)
                    entries.append(entry)
                    return finish(.failure(Self.map(error)))
                }
            }
            entry.status = response.status
            entry.responseBody = String(decoding: response.body, as: UTF8.self)
            entry.latencyMs = Int((clock() - t0) * 1000)
            developerLog?(entry)
            entries.append(entry)
            // A real request reads or writes the same prefix, so no warm-up is due for a while after it.
            if config.warmCache, (200..<300).contains(response.status) { warmth.touch(Self.prefix(config, key: key), at: sentAt) }
            if case .object(let root)? = JSONValue.parse(response.body), let u = Usage.from(root["usage"]) { usage.append(u) }
            switch conv.receive(response, now: now, dates: dates, final: last) {
            case .again: continue
            case .done(let end): return finish(.success(end))
            case .failed(let f): return finish(.failure(f))
            }
        }
    }

    /// One streamed request, read to its end. A whole answer comes back as the non-streamed one would
    /// (the rebuilt message, or an error status with its body), so `Conversation.receive` reads it as
    /// today; a stream that breaks, errs or is cancelled is a failure, and nothing of it is kept.
    private func streamed(_ request: HTTPRequest, tool: (String) -> Void)
        async -> (result: Result<HTTPResponse, InterpretFailure>, status: Int?, firstEvent: TimeInterval?) {
        let s: HTTPStream
        do { s = try await transport.stream(request) } catch { return (.failure(Self.map(error)), nil, nil) }
        var firstEvent: TimeInterval?
        var body = Data()
        var assembler = StreamAssembler()
        do {
            for try await chunk in s.chunks {
                guard (200..<300).contains(s.status) else { body.append(chunk); continue }
                let fed = assembler.feed(chunk)
                if fed.event, firstEvent == nil { firstEvent = clock() }
                fed.tools.forEach(tool)
                if fed.end != nil { break }
            }
        } catch {
            return (.failure(Self.map(error)), s.status, firstEvent)
        }
        guard (200..<300).contains(s.status) else { return (.success(HTTPResponse(status: s.status, headers: s.headers, body: body)), s.status, firstEvent) }
        switch assembler.finish() {
        case .message(let m): return (.success(HTTPResponse(status: s.status, headers: s.headers, body: Self.encode(m))), s.status, firstEvent)
        case .whole(let d): return (.success(HTTPResponse(status: s.status, headers: s.headers, body: d)), s.status, firstEvent)
        case .failed(let f): return (.failure(f), s.status, firstEvent)
        }
    }

    /// "Sına": one tiny call that costs no tokens (GET /v1/models/{model}). On the relay it checks the install token.
    public func check(key: String) async -> KeyCheck {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .failed(.noKey) }
        let request = HTTPRequest(url: Self.base(config).appendingPathComponent("v1/models/\(config.models.agent.id)"), method: "GET",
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

    static func headers(key: String, config: AgentConfig) -> [String: String] {
        let auth: String
        switch config.connection {
        case .direct: auth = "x-api-key"
        case .relay: auth = "offload-install-token"
        }
        return [auth: key, "anthropic-version": config.apiVersion, "content-type": "application/json"]
    }

    static func base(_ config: AgentConfig) -> URL {
        switch config.connection {
        case .direct: return config.baseURL
        case .relay(let url): return url
        }
    }

    /// The tools, frozen bytes (`Prompts/agent_tools.json`). No strict mode: a compiled grammar for the
    /// operations took about 25 s live (2026-11-29); every input is checked by the core's decoder instead.
    public static var tools: JSONValue { PromptFile.json("agent_tools") }

    /// The tools; without reminders, no tool offers or names remind_minutes or remind_said.
    public static func tools(reminders: Bool) -> JSONValue {
        guard !reminders, case .array(let all) = tools else { return tools }
        return .array(all.map { tool in
            guard case .object(var t) = tool else { return tool }
            if case .string(let d)? = t["description"] {
                t["description"] = .string(d.replacingOccurrences(of: ", size, reminder.", with: ", size.")
                    .replacingOccurrences(of: "minutes, remind_minutes or deadline", with: "minutes or deadline"))
            }
            if case .object(var schema)? = t["input_schema"], case .object(var props)? = schema["properties"] {
                props["remind_minutes"] = nil
                props["remind_said"] = nil
                schema["properties"] = .object(props)
                if case .array(let req)? = schema["required"] { schema["required"] = .array(req.filter { $0 != .string("remind_minutes") && $0 != .string("remind_said") }) }
                t["input_schema"] = .object(schema)
            }
            return .object(t)
        })
    }

    /// With memory, `keep` and `forget` come after the rest, so the list without them is what it was.
    /// With relations, `add` and `edit` gain the `after` field of `agent_relations_tools.json`, and nothing else differs.
    public static func tools(reminders: Bool, memory: Bool, relations: Bool = false) -> JSONValue {
        var base = tools(reminders: reminders)
        if relations, case .array(let all) = base, case .object(let fields) = PromptFile.json("agent_relations_tools") {
            base = .array(all.map { tool in
                guard case .object(var t) = tool, case .string(let name)? = t["name"], case .object(let more)? = fields[name],
                      case .object(var schema)? = t["input_schema"], case .object(var props)? = schema["properties"] else { return tool }
                props.merge(more) { _, new in new }
                schema["properties"] = .object(props)
                t["input_schema"] = .object(schema)
                return .object(t)
            })
        }
        guard memory, case .array(let all) = base, case .array(let more) = PromptFile.json("agent_memory_tools") else { return base }
        return .array(all + more)
    }

    public static func system(_ language: AppLanguage, reminders: Bool = true, memory: Bool = false, relations: Bool = false) -> String {
        var text = PromptFile.text("agent_system")
        if !reminders {
            text = text.split(separator: "\n", omittingEmptySubsequences: false)
                .filter { !$0.hasPrefix("- The app reminds him by itself") }.joined(separator: "\n")
        }
        // A section of its own after the rest, so the text without it is byte for byte what it was.
        if memory { text += "\n" + PromptFile.text("agent_memory") }
        if relations { text += "\n" + PromptFile.text("agent_relations") }
        return text + "\n\nLANGUAGE: write every line, question and ready answer in \(language.promptName)."
    }

    /// Prompt caching (platform.claude.com/docs/en/build-with-claude/prompt-caching, read 2026-11-29):
    /// render order is tools → system → messages; one explicit breakpoint on the system block caches
    /// tools and system, and the top-level `cache_control` (automatic caching) moves a breakpoint
    /// forward over the growing conversation. Tool calls may come several in one message.
    /// `tools: false` is the turn's last request past the step limit: the tools stay in the request
    /// (the cached prefix is the same) but none may be called.
    public static func body(_ conv: Conversation, config: AgentConfig, tools: Bool = true) -> JSONValue {
        var body = messageBody(conv, config: config, tools: tools)
        // Streaming is a property of the request, not of the cached prefix.
        if config.streaming, case .object(var o) = body { o["stream"] = .bool(true); body = .object(o) }
        return body
    }

    private static func messageBody(_ conv: Conversation, config: AgentConfig, tools: Bool) -> JSONValue {
        var body: [String: JSONValue] = [
            "model": .string(config.models.agent.id),
            "max_tokens": .number(Double(config.models.agent.maxTokens)),
            "cache_control": .object(["type": .string("ephemeral")]),
            "tools": Self.tools(reminders: config.reminders, memory: config.memory, relations: config.relations),
            "tool_choice": .object(["type": .string(tools ? "auto" : "none")]),
            "system": .array([.object([
                "type": .string("text"),
                "text": .string(system(config.language, reminders: config.reminders, memory: config.memory, relations: config.relations)),
                "cache_control": .object(["type": .string("ephemeral")]),
            ])]),
            "messages": .array(conv.messages),
            "output_config": .object(["effort": .string(config.models.agent.effort)]),
        ]
        if !config.models.agent.thinking { body["thinking"] = .object(["type": .string("disabled")]) }
        return .object(body)
    }

    /// The cache warm-up (claude-api reference, prompt-caching.md "Pre-warming the cache", read 2026-12-10):
    /// `max_tokens: 0` makes the API read the prompt, write the cache at the system block's breakpoint and
    /// return at once with no content and no output tokens. Built from the real request, so model, tools,
    /// system, effort and thinking are the same bytes; what differs is what the reference asks for: no
    /// top-level `cache_control` (automatic caching would key an entry to the placeholder), a placeholder
    /// user message that is read and never answered, and never `stream` (rejected with `max_tokens: 0`).
    public static func warmBody(config: AgentConfig) -> JSONValue {
        guard case .object(var body) = messageBody(Conversation(id: "warm"), config: config, tools: true) else { return .null }
        body["max_tokens"] = .number(0)
        body["cache_control"] = nil
        body["messages"] = .array([.object(["role": .string("user"), "content": .string("warmup")])])
        return .object(body)
    }

    /// Sorted keys, so the same input always gives the same bytes (snapshot tests, prompt caching).
    public static func encode(_ v: JSONValue) -> Data {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return (try? e.encode(v)) ?? Data()
    }

    // MARK: - Failures (pure)

    /// The API's status and error type, mapped to one calm state.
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
