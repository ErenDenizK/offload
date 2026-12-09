#if DEBUG
import Foundation
import OffloadKit
import OffloadCore

/// Debug only: `-cannedAI '<script>'` answers the agent with no network, no key and no cost, so a turn can be tried
/// end to end on the simulator. The script is the model's side of one turn, as JSON: an array of rounds, each an array
/// of Messages API content blocks (the kit's ScriptedTransport format), for example
///
///     [[{"type":"tool_use","name":"add","input":{"title":"Kitap iade","day":"{{day+1}}","when_said":"yarın","span":"yarın kitap iade"}}],
///      [{"type":"tool_use","name":"say","input":{"text":"Yarına koydum."}}]]
///
/// Round k of a turn (counted from his words in the request) gets script round k; past the end, the last round again.
/// Tool call ids may be left out. `{{today}}` and `{{day+N}}` become ISO days from the request's own "now" line, so a
/// script fits any clock (a sample day included). A round with no tool call is plain text and ends the turn. A plain
/// string that is not a JSON array is answered as one text block (the agent's reply).
/// `-cannedDelay s` (default 1.2) per request; `-cannedUsage 'in,out'` reports those tokens per request (default 0,0),
/// so the usage meter moves in checks. With `-autoSay '<words>'` the app types those words on the stage 2 s after
/// launch and finishes.
struct CannedTransport: Transport {
    /// The rounds as JSON (kept as bytes so the transport stays Sendable).
    let script: Data
    let delay: Double
    var tokens: (input: Int, output: Int) = (0, 0)

    static var fromArguments: CannedTransport? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-cannedAI"), i + 1 < a.count else { return nil }
        let d = a.firstIndex(of: "-cannedDelay").flatMap { $0 + 1 < a.count ? Double(a[$0 + 1]) : nil } ?? 1.2
        let u = a.firstIndex(of: "-cannedUsage").flatMap { $0 + 1 < a.count ? a[$0 + 1].split(separator: ",").compactMap { Int($0) } : nil } ?? []
        let raw = a[i + 1]
        var script = Data(raw.utf8)
        if (try? JSONSerialization.jsonObject(with: script)) as? [[Any]] == nil {
            script = (try? JSONSerialization.data(withJSONObject: [[["type": "text", "text": raw]]])) ?? Data()
        }
        return CannedTransport(script: script, delay: d, tokens: u.count == 2 ? (u[0], u[1]) : (0, 0))
    }

    static var autoSay: String? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-autoSay"), i + 1 < a.count else { return nil }
        return a[i + 1]
    }

    /// `-cannedFail <offline|timeout|refusal|truncated|status>` (the cold walk): every request fails that way, so each
    /// failure line can be seen without a network or a key (a number is an HTTP status with an API error body).
    static var fail: String? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-cannedFail"), i + 1 < a.count else { return nil }
        return a[i + 1]
    }

    func send(_ request: HTTPRequest) async throws(TransportError) -> HTTPResponse {
        try? await Task.sleep(for: .seconds(delay))
        if let f = Self.fail {
            switch f {
            case "offline": throw .offline
            case "timeout": throw .timeout
            case "refusal", "truncated":
                let body: [String: Any] = ["id": "msg_canned", "type": "message", "role": "assistant", "model": "canned", "content": [],
                                           "stop_reason": f == "refusal" ? "refusal" : "max_tokens", "stop_sequence": NSNull(),
                                           "usage": ["input_tokens": 0, "output_tokens": 0]]
                return HTTPResponse(status: 200, headers: ["content-type": "application/json"], body: (try? JSONSerialization.data(withJSONObject: body)) ?? Data())
            default:
                let status = Int(f) ?? 500
                let body: [String: Any] = ["type": "error", "error": ["type": "api_error", "message": "canned \(status)"]]
                return HTTPResponse(status: status, headers: ["content-type": "application/json"], body: (try? JSONSerialization.data(withJSONObject: body)) ?? Data())
            }
        }
        // The key check (`GET /v1/models/<id>`, free): a 200 that uses no script round (after -cannedFail above).
        if request.method == "GET" { return HTTPResponse(status: 200, headers: ["content-type": "application/json"], body: Data("{}".utf8)) }
        let messages = (request.body.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any])?["messages"] as? [[String: Any]] ?? []
        let (round, today) = Self.read(messages)
        let rounds = (try? JSONSerialization.jsonObject(with: script)) as? [[Any]] ?? []
        guard !rounds.isEmpty else { throw .other("empty script") }
        let blocks = rounds[min(round, rounds.count - 1)]
        var calls = false
        let content: [Any] = blocks.enumerated().map { i, b in
            guard var o = b as? [String: Any] else { return b }
            if o["type"] as? String == "tool_use" {
                calls = true
                if o["id"] == nil { o["id"] = "toolu_canned_\(round)_\(i)" }
                if let input = o["input"], let today { o["input"] = Self.days(input, today: today) }
            }
            return o
        }
        let body: [String: Any] = [
            "id": "msg_canned", "type": "message", "role": "assistant", "model": "canned",
            "content": content,
            "stop_reason": calls ? "tool_use" : "end_turn", "stop_sequence": NSNull(),
            "usage": ["input_tokens": tokens.input, "output_tokens": tokens.output, "cache_creation_input_tokens": 0, "cache_read_input_tokens": 0],
        ]
        let data = (try? JSONSerialization.data(withJSONObject: body)) ?? Data()
        return HTTPResponse(status: 200, headers: ["content-type": "application/json"], body: data)
    }

    /// The round of this turn (assistant messages since his words) and the day of the turn's "now" line.
    static func read(_ messages: [[String: Any]]) -> (round: Int, today: Day?) {
        func text(_ m: [String: Any]) -> String {
            ((m["content"] as? [[String: Any]]) ?? []).compactMap { $0["text"] as? String }.joined(separator: "\n")
        }
        guard let start = messages.lastIndex(where: { $0["role"] as? String == "user" && text($0).contains("<words>") }) else { return (0, nil) }
        let round = messages[(start + 1)...].filter { $0["role"] as? String == "assistant" }.count
        return (round, nowDay(text(messages[start])))
    }

    static let months = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]

    /// "now: Pazartesi 30 Kasım 2026, 14:05" → the day.
    static func nowDay(_ text: String) -> Day? {
        guard let line = text.split(separator: "\n").first(where: { $0.hasPrefix("now: ") }) else { return nil }
        let w = line.dropFirst(5).split(separator: " ").map { String($0).trimmingCharacters(in: .punctuationCharacters) }
        guard w.count >= 4, let d = Int(w[1]), let m = months.firstIndex(of: w[2]), let y = Int(w[3]) else { return nil }
        return Day(year: y, month: m + 1, day: d)
    }

    /// `{{today}}` and `{{day+N}}` in every string of a tool input.
    static func days(_ v: Any, today: Day) -> Any {
        switch v {
        case let s as String:
            var out = s.replacingOccurrences(of: "{{today}}", with: today.iso)
            while let r = out.range(of: #"\{\{day\+(\d+)\}\}"#, options: .regularExpression) {
                let n = Int(out[r].filter(\.isNumber)) ?? 0
                out.replaceSubrange(r, with: today.adding(days: n).iso)
            }
            return out
        case let a as [Any]: return a.map { days($0, today: today) }
        case let o as [String: Any]: return o.mapValues { days($0, today: today) }
        default: return v
        }
    }
}
#endif
