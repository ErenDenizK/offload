import Foundation
import OffloadCore
@testable import OffloadKit

func day(_ s: String) -> Day { Day(iso: s)! }
func time(_ s: String) -> ClockTime { ClockTime(hhmm: s)! }
func now(_ d: String, _ t: String) -> Now { Now(day: day(d), time: time(t)) }
func json(_ s: String) -> JSONValue { JSONValue.parse(Data(s.utf8))! }

/// Cumartesi 28 Kasım 2026, 12:40 (the capture test's default now).
let saturday = now("2026-11-28", "12:40")

/// A Date for a local Istanbul wall-clock time.
func date(_ d: String, _ t: String) -> Date {
    var c = DateComponents()
    let dd = day(d), tt = time(t)
    c.year = dd.year; c.month = dd.month; c.day = dd.day; c.hour = tt.hour; c.minute = tt.minute
    return Calendar.offload.date(from: c)!
}

let testDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let fixtures = testDir.appendingPathComponent("Fixtures")
let repoRoot = testDir.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

/// A Messages API response with one (empty) thinking block first, then the text, as Haiku 5.5 answers.
func message(_ text: String, stop: String = "end_turn", input: Int = 1800, output: Int = 220, cacheRead: Int = 0) -> HTTPResponse {
    let body: JSONValue = .object([
        "id": .string("msg_test"), "type": .string("message"), "role": .string("assistant"), "model": .string("claude-haiku-5-5"),
        "content": .array([
            .object(["type": .string("thinking"), "thinking": .string(""), "signature": .string("sig")]),
            .object(["type": .string("text"), "text": .string(text)]),
        ]),
        "stop_reason": .string(stop), "stop_sequence": .null,
        "usage": .object(["input_tokens": .number(Double(input)), "output_tokens": .number(Double(output)),
                          "cache_creation_input_tokens": .number(0), "cache_read_input_tokens": .number(Double(cacheRead))]),
    ])
    return HTTPResponse(status: 200, headers: ["request-id": "req_test"], body: Interpreter.encode(body))
}

func errorResponse(_ status: Int, type: String, code: String? = nil, headers: [String: String] = [:]) -> HTTPResponse {
    var e: [String: JSONValue] = ["type": .string(type), "message": .string("fake")]
    if let code { e["details"] = .object(["error_code": .string(code)]) }
    let body: JSONValue = .object(["type": .string("error"), "error": .object(e), "request_id": .string("req_x")])
    return HTTPResponse(status: status, headers: headers, body: Interpreter.encode(body))
}

/// Replays canned answers in order and records every request it saw.
actor FakeTransport: Transport {
    enum Reply { case response(HTTPResponse), failure(TransportError) }
    private var replies: [Reply]
    private(set) var seen: [HTTPRequest] = []

    init(_ replies: [Reply]) { self.replies = replies }

    func send(_ request: HTTPRequest) async throws(TransportError) -> HTTPResponse {
        seen.append(request)
        guard !replies.isEmpty else { throw .other("no canned reply") }
        switch replies.removeFirst() {
        case .response(let r): return r
        case .failure(let e): throw e
        }
    }
}

extension InterpretResult {
    var understanding: Understanding? { if case .success(let u) = outcome { return u } else { return nil } }
    var failure: InterpretFailure? { if case .failure(let f) = outcome { return f } else { return nil } }
}

func ops(_ s: String) throws -> [Op] { try OpDecoder.decode(Data(s.utf8)).ops }
