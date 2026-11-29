import Foundation
import OffloadCore

/// The result of one assistant turn: the conversation as it now stands, how the turn ended, and
/// what every request cost.
public struct AssistResult: Hashable, Sendable {
    public var conversation: Conversation
    public var outcome: Result<TurnEnd, InterpretFailure>
    public var usage: [Usage]

    public init(conversation: Conversation, outcome: Result<TurnEnd, InterpretFailure>, usage: [Usage] = []) {
        self.conversation = conversation
        self.outcome = outcome
        self.usage = usage
    }
}

/// Runs the tool loop through an injected transport. Requests are built by `body`, which is pure.
public struct Assistant: Sendable {
    public var config: InterpreterConfig
    let transport: any Transport

    public init(transport: any Transport, config: InterpreterConfig = .init()) {
        self.transport = transport
        self.config = config
    }

    public func turn(_ conversation: Conversation, words: String, state: OffloadState, now: Now, key: String?) async -> AssistResult {
        var conv = conversation
        guard let key, !key.isEmpty else { return AssistResult(conversation: conv, outcome: .failure(.noKey)) }
        conv.begin(words: words, state: state, now: now, language: config.language)
        var usage: [Usage] = []
        while conv.requests < Conversation.maxRequests {
            conv.countRequest()
            let request = HTTPRequest(url: config.baseURL.appendingPathComponent("v1/messages"), method: "POST",
                                      headers: Interpreter.headers(key: key, config: config),
                                      body: Interpreter.encode(Self.body(conv, config: config)), timeout: config.timeout)
            let response: HTTPResponse
            do { response = try await transport.send(request) } catch {
                return AssistResult(conversation: conv, outcome: .failure(Interpreter.map(error)), usage: usage)
            }
            if case .object(let root)? = JSONValue.parse(response.body), let u = Usage.from(root["usage"]) { usage.append(u) }
            switch conv.receive(response, state: state, now: now) {
            case .again: continue
            case .done(let end): return AssistResult(conversation: conv, outcome: .success(end), usage: usage)
            case .failed(let f): return AssistResult(conversation: conv, outcome: .failure(f), usage: usage)
            }
        }
        // Past the step limit: nothing changes, the words stay.
        return AssistResult(conversation: conv, outcome: .failure(.malformed("step limit")), usage: usage)
    }

    // MARK: - Request (pure)

    /// The tools, frozen bytes: strict where every parameter is required; `simulate` carries the
    /// operations schema and is not strict, because the API counts at most 24 optional parameters
    /// across all strict schemas of a request and the operations alone use 23 of them
    /// (platform.claude.com/docs/en/build-with-claude/structured-outputs, "Schema complexity limits").
    /// Its input is checked by the core's strict decoder instead.
    public static var tools: JSONValue {
        guard case .array(let defs) = PromptFile.json("assistant_tools") else { return .array([]) }
        return .array(defs.map { d in
            guard case .object(var o) = d, o["input_schema"] == .string("OPS") else { return d }
            var item = JSONValue.null
            if case .object(let s) = OperationsSchema.wire, case .object(let p)? = s["properties"], case .object(let ops)? = p["ops"] {
                item = ops["items"] ?? .null
            }
            o["input_schema"] = .object(["type": .string("object"),
                                         "properties": .object(["ops": .object(["type": .string("array"), "items": item])]),
                                         "required": .array([.string("ops")]), "additionalProperties": .bool(false)])
            return .object(o)
        })
    }

    public static func system(_ language: AppLanguage) -> String {
        PromptFile.text("assistant_system") + "\n\nLANGUAGE: write every line, question and answer in \(language.promptName)."
    }

    /// Prompt caching (platform.claude.com/docs/en/build-with-claude/prompt-caching, read 2026-11-29):
    /// render order is tools → system → messages; one explicit breakpoint on the system block caches
    /// tools and system (minimum 512 tokens on Haiku 5.5 and Sonnet 5.5), and the top-level
    /// `cache_control` (automatic caching) moves a breakpoint forward over the growing conversation.
    /// Tool use: platform.claude.com/docs/en/agents-and-tools/tool-use/overview and
    /// .../handle-tool-calls (tool_result first in the user message, `is_error` for failures).
    public static func body(_ conv: Conversation, config: InterpreterConfig) -> JSONValue {
        .object([
            "model": .string(config.models.assistant.id),
            "max_tokens": .number(Double(config.models.assistant.maxTokens)),
            "cache_control": .object(["type": .string("ephemeral")]),
            "tools": tools,
            "tool_choice": .object(["type": .string("auto"), "disable_parallel_tool_use": .bool(true)]),
            "system": .array([.object([
                "type": .string("text"),
                "text": .string(system(config.language)),
                "cache_control": .object(["type": .string("ephemeral")]),
            ])]),
            "messages": .array(conv.messages),
            "output_config": .object(["effort": .string(config.models.assistant.effort)]),
        ])
    }
}
