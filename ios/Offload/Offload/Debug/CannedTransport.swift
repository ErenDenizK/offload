#if DEBUG
import Foundation
import OffloadKit

/// Debug only: `-cannedAI '<fast-path JSON>'` answers every interpreter call with that text after `-cannedDelay`
/// seconds (default 1.2), as a Messages API reply, so placing can be tried end to end on the simulator with no key
/// and no cost. With `-autoSay '<words>'` the app types those words on the stage 2 s after launch and finishes.
/// `-cannedUsage 'in,out'` reports those token counts (default 0,0), so the usage meter's spend moves in checks.
struct CannedTransport: Transport {
    let text: String
    let delay: Double
    var tokens: (input: Int, output: Int) = (0, 0)

    static var fromArguments: CannedTransport? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-cannedAI"), i + 1 < a.count else { return nil }
        let d = a.firstIndex(of: "-cannedDelay").flatMap { $0 + 1 < a.count ? Double(a[$0 + 1]) : nil } ?? 1.2
        let u = a.firstIndex(of: "-cannedUsage").flatMap { $0 + 1 < a.count ? a[$0 + 1].split(separator: ",").compactMap { Int($0) } : nil } ?? []
        return CannedTransport(text: a[i + 1], delay: d, tokens: u.count == 2 ? (u[0], u[1]) : (0, 0))
    }

    static var autoSay: String? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-autoSay"), i + 1 < a.count else { return nil }
        return a[i + 1]
    }

    func send(_ request: HTTPRequest) async throws(TransportError) -> HTTPResponse {
        try? await Task.sleep(for: .seconds(delay))
        let body: [String: Any] = [
            "id": "msg_canned", "type": "message", "role": "assistant", "model": "canned",
            "content": [["type": "text", "text": text]],
            "stop_reason": "end_turn", "stop_sequence": NSNull(),
            "usage": ["input_tokens": tokens.input, "output_tokens": tokens.output, "cache_creation_input_tokens": 0, "cache_read_input_tokens": 0],
        ]
        let data = (try? JSONSerialization.data(withJSONObject: body)) ?? Data()
        return HTTPResponse(status: 200, headers: ["content-type": "application/json"], body: data)
    }
}
#endif
