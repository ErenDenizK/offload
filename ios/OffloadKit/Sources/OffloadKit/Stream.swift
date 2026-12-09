import Foundation
import OffloadCore

/// Rebuilds one Messages API answer from its server-sent events, so the rest of the turn reads it exactly
/// as a non-streamed answer (`Conversation.receive` does not change). Pure: bytes in, events out.
/// Event names and payloads: the `claude-api` skill (curl/examples.md "Streaming (SSE)", the Python
/// streaming event table, and its latency probe's parser), read 2026-12-09.
struct StreamAssembler {
    enum End: Hashable {
        /// The whole message, as the non-streamed answer has it.
        case message(JSONValue)
        /// The answer was not a stream at all (a whole JSON body, or an error page): read it as today.
        case whole(Data)
        case failed(InterpretFailure)
    }

    /// What one piece of the stream brought.
    struct Fed: Hashable {
        /// At least one event was complete.
        var event = false
        /// Tool calls whose blocks started, by name, in order.
        var tools: [String] = []
        var end: End?
    }

    private var buffer = Data()
    private var raw = Data()
    private var eventName: String?
    private var dataLines: [String] = []
    private var sawEvent = false
    private var message: [String: JSONValue]?
    private var blocks: [Int: [String: JSONValue]] = [:]
    private var json: [Int: String] = [:]
    private(set) var end: End?

    /// Feeds one piece. Lines are cut at "\n" (a "\r" before it is dropped); an empty line ends an event.
    mutating func feed(_ chunk: Data) -> Fed {
        var fed = Fed()
        guard end == nil else { return fed }
        if !sawEvent { raw.append(chunk) }
        buffer.append(chunk)
        while end == nil, let nl = buffer.firstIndex(of: 0x0A) {
            var line = buffer[buffer.startIndex..<nl]
            buffer = Data(buffer[buffer.index(after: nl)...])
            if line.last == 0x0D { line = line.dropLast() }
            let text = String(decoding: line, as: UTF8.self)
            if text.isEmpty {
                dispatch(&fed)
            } else if text.hasPrefix("data:") {
                dataLines.append(Self.field(text, "data:"))
            } else if text.hasPrefix("event:") {
                eventName = Self.field(text, "event:")
            }
            // Comments (":") and unknown fields are ignored, as the SSE format says.
        }
        fed.end = end
        return fed
    }

    /// The connection closed. Without `message_stop` the answer is incomplete: treated as a dropped connection.
    mutating func finish() -> End {
        if let end { return end }
        var fed = Fed()
        if !dataLines.isEmpty { dispatch(&fed) }
        if let end { return end }
        let result: End = sawEvent ? .failed(.offline) : .whole(raw)
        end = result
        return result
    }

    private static func field(_ line: String, _ name: String) -> String {
        var v = line.dropFirst(name.count)
        if v.first == " " { v = v.dropFirst() }
        return String(v)
    }

    private mutating func dispatch(_ fed: inout Fed) {
        defer { eventName = nil; dataLines = [] }
        guard !dataLines.isEmpty, case .object(let p)? = JSONValue.parse(Data(dataLines.joined(separator: "\n").utf8)) else { return }
        sawEvent = true
        raw = Data()
        fed.event = true
        var type = eventName
        if case .string(let t)? = p["type"] { type = t }
        func index() -> Int? { if case .number(let n)? = p["index"] { return Int(n) } else { return nil } }
        switch type {
        case "message_start":
            guard case .object(var m)? = p["message"] else { end = .failed(.malformed("message_start without a message")); return }
            m["content"] = .array([])
            message = m
        case "content_block_start":
            guard let i = index(), case .object(let b)? = p["content_block"] else { return }
            blocks[i] = b
            if b["type"] == .string("tool_use") {
                json[i] = ""
                if case .string(let name)? = b["name"] { fed.tools.append(name) }
            }
        case "content_block_delta":
            guard let i = index(), var b = blocks[i], case .object(let d)? = p["delta"] else { return }
            if d["type"] == .string("input_json_delta") {
                if case .string(let part)? = d["partial_json"] { json[i, default: ""] += part }
                return
            }
            // text_delta adds to "text", thinking_delta to "thinking", signature_delta to "signature": every
            // string a delta carries is added to the block's field of the same name.
            // Not confirmed in the skill: the field name of signature_delta ("signature" assumed).
            for (k, v) in d where k != "type" {
                guard case .string(let s) = v else { continue }
                if case .string(let old)? = b[k] { b[k] = .string(old + s) } else { b[k] = .string(s) }
            }
            blocks[i] = b
        case "content_block_stop":
            guard let i = index(), let text = json[i] else { return }
            // The API sends a tool's input whole once each key is complete (no eager streaming is asked for).
            guard let input = text.isEmpty ? .object([:]) : JSONValue.parse(Data(text.utf8)) else {
                end = .failed(.malformed("tool input is not JSON"))
                return
            }
            blocks[i]?["input"] = input
            json[i] = nil
        case "message_delta":
            guard message != nil else { return }
            if case .object(let d)? = p["delta"] { for (k, v) in d { message?[k] = v } }
            if case .object(let u)? = p["usage"] {
                var usage: [String: JSONValue] = [:]
                if case .object(let old)? = message?["usage"] { usage = old }
                for (k, v) in u { usage[k] = v }
                message?["usage"] = .object(usage)
            }
        case "message_stop":
            guard var m = message else { end = .failed(.malformed("message_stop before message_start")); return }
            m["content"] = .array(blocks.keys.sorted().compactMap { blocks[$0].map(JSONValue.object) })
            end = .message(.object(m))
        case "error":
            end = .failed(Self.failure(p))
        default:
            // "ping" and any event type added later.
            break
        }
    }

    /// An `error` event mid-stream, mapped as the same error would be as an HTTP status.
    static func failure(_ p: [String: JSONValue]) -> InterpretFailure {
        var type: String?
        if case .object(let e)? = p["error"], case .string(let t)? = e["type"] { type = t }
        let status: Int
        switch type {
        case "invalid_request_error": status = 400
        case "authentication_error": status = 401
        case "billing_error": status = 402
        case "permission_error": status = 403
        case "not_found_error": status = 404
        case "request_too_large": status = 413
        case "rate_limit_error": status = 429
        case "timeout_error": status = 504
        case "overloaded_error": status = 529
        default: status = 500
        }
        return Agent.failure(status: status, headers: [:], body: Agent.encode(.object(p)))
    }
}
