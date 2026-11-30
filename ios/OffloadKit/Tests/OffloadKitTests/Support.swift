import Foundation
import OffloadCore
@testable import OffloadKit

func day(_ s: String) -> Day { Day(iso: s)! }
func time(_ s: String) -> ClockTime { ClockTime(hhmm: s)! }
func now(_ d: String, _ t: String) -> Now { Now(day: day(d), time: time(t)) }
func json(_ s: String) -> JSONValue { JSONValue.parse(Data(s.utf8))! }

/// Cumartesi 28 Kasım 2026, 12:40 (the tests' default now).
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

func ops(_ s: String) throws -> [Op] { try OpDecoder.decode(Data(s.utf8)).ops }

/// A fixed fake state: a small thing today, a timed entry, a weekly class, a work with a deadline,
/// and one thing closed today.
func sampleState(_ n: Now = saturday) throws -> OffloadState {
    let out = Reducer.reduce(OffloadState(), try ops("""
    {"ops":[
     {"op":"add","title":"Çamaşırları as","area":"home","day":"2026-11-28"},
     {"op":"add","title":"Dişçi","kind":"fixed","area":"myself","day":"2026-11-28","time":"16:00"},
     {"op":"add","title":"Fizik","kind":"fixed","area":"school","weekly":"tue","time":"10:00","minutes":110},
     {"op":"add","title":"Dönem projesi","area":"school","hours":20,"deadline":"2026-12-04"},
     {"op":"add","title":"Faturayı öde","area":"official","deadline":"2026-11-30","deadline_time":"17:00"},
     {"op":"add","title":"Annemi ara","area":"social"}
    ]}
    """), now: n)
    precondition(out.rejected.isEmpty)
    return Reducer.reduce(out.state, [Op(.close("n6"))], now: n).state
}

/// A fake day with a little of everything: a class, things on today, a passed deadline, a work, a waiting thing.
func fakeDay(_ n: Now = saturday) throws -> OffloadState {
    let today = n.day
    let out = Reducer.reduce(OffloadState(), [
        Op(.add(NewThing(title: "Fizik dersi", kind: .fixed, area: .school, when: .time(today, time("15:00"))))),
        Op(.add(NewThing(title: "Duş", when: .day(today, part: nil)))),
        Op(.add(NewThing(title: "Çamaşırları as", area: .home, when: .day(today, part: .evening)))),
        Op(.add(NewThing(title: "Kira dekontu", area: .official, deadline: Deadline(day: today.adding(days: -2))))),
        Op(.add(NewThing(title: "Dönem raporu", area: .school, deadline: Deadline(day: today.adding(days: 4)), hours: 6))),
        Op(.add(NewThing(title: "Kitap iadesi"))),
    ], now: n)
    precondition(out.rejected.isEmpty)
    return out.state
}

// MARK: - Scripted model answers

/// One tool call of a scripted answer.
func use(_ name: String, _ input: String = "{}", id: String? = nil) -> JSONValue {
    .object(["type": .string("tool_use"), "id": .string(id ?? "tu_\(name)_\(abs(input.hashValue) % 100_000)"), "name": .string(name), "input": json(input)])
}

/// A Messages API response: an (empty) thinking block first, as the models answer, then the blocks.
func answer(_ blocks: [JSONValue], stop: String? = nil, input: Int = 1800, output: Int = 220, cacheRead: Int = 0) -> HTTPResponse {
    let tools = blocks.contains { if case .object(let o) = $0 { return o["type"] == .string("tool_use") } else { return false } }
    let body: JSONValue = .object([
        "id": .string("msg_test"), "type": .string("message"), "role": .string("assistant"), "model": .string("claude-sonnet-5-5"),
        "content": .array([.object(["type": .string("thinking"), "thinking": .string(""), "signature": .string("sig")])] + blocks),
        "stop_reason": .string(stop ?? (tools ? "tool_use" : "end_turn")), "stop_sequence": .null,
        "usage": .object(["input_tokens": .number(Double(input)), "output_tokens": .number(Double(output)),
                          "cache_creation_input_tokens": .number(0), "cache_read_input_tokens": .number(Double(cacheRead))]),
    ])
    return HTTPResponse(status: 200, headers: ["request-id": "req_test"], body: Agent.encode(body))
}

func text(_ s: String) -> JSONValue { .object(["type": .string("text"), "text": .string(s)]) }

func errorResponse(_ status: Int, type: String, code: String? = nil, headers: [String: String] = [:]) -> HTTPResponse {
    var e: [String: JSONValue] = ["type": .string(type), "message": .string("fake")]
    if let code { e["details"] = .object(["error_code": .string(code)]) }
    let body: JSONValue = .object(["type": .string("error"), "error": .object(e), "request_id": .string("req_x")])
    return HTTPResponse(status: status, headers: headers, body: Agent.encode(body))
}

/// Replays scripted answers in order and records every request it saw.
final class FakeTransport: Transport, @unchecked Sendable {
    enum Reply { case response(HTTPResponse), failure(TransportError) }
    private let lock = NSLock()
    private var replies: [Reply]
    private var requests: [HTTPRequest] = []

    init(_ replies: [Reply]) { self.replies = replies }
    init(_ answers: [[JSONValue]]) { replies = answers.map { .response(answer($0)) } }

    var seen: [HTTPRequest] { lock.withLock { requests } }
    func add(_ answers: [[JSONValue]]) { lock.withLock { replies += answers.map { .response(answer($0)) } } }
    func add(_ more: [Reply]) { lock.withLock { replies += more } }

    func send(_ request: HTTPRequest) async throws(TransportError) -> HTTPResponse {
        let reply: Reply? = lock.withLock {
            requests.append(request)
            return replies.isEmpty ? nil : replies.removeFirst()
        }
        switch reply {
        case .response(let r)?: return r
        case .failure(let e)?: throw e
        case nil: throw .other("no scripted answer")
        }
    }

    /// The body of request `i` (0 = the first).
    func body(_ i: Int) -> [String: JSONValue] {
        let all = seen
        guard i < all.count, let d = all[i].body, case .object(let o)? = JSONValue.parse(d) else { return [:] }
        return o
    }

    /// Every message the model was sent in request `i`, as one JSON text.
    func sent(_ i: Int) -> String {
        guard case .array(let messages)? = body(i)["messages"] else { return "" }
        return String(decoding: Agent.encode(.array(messages)), as: UTF8.self)
    }
}

// MARK: - Driving a Session with an agent

/// A Session with a scripted agent behind it: runs the effects a real app would run, without waiting.
struct Rig {
    var session: Session
    let transport: FakeTransport
    var agent: Agent
    var key: String? = "test-key"
    var clock: Date

    init(_ state: OffloadState = OffloadState(), at: Date = date("2026-11-28", "12:40"), script: [[JSONValue]] = []) {
        session = Session(Snapshot(state: state))
        transport = FakeTransport(script)
        agent = Agent(transport: transport)
        clock = at
    }

    /// Sends one event and runs every agent turn it starts (and the turns those start).
    @discardableResult
    mutating func send(_ event: Session.Event, settle: Bool = true) async -> [Session.Effect] {
        var all: [Session.Effect] = []
        var queue = session.handle(event, at: clock)
        while !queue.isEmpty {
            let e = queue.removeFirst()
            all.append(e)
            switch e {
            case .assist(let call):
                let result = await agent.turn(call, key: key)
                clock = clock.addingTimeInterval(2)
                queue += session.handle(.assisted(token: call.token, result), at: clock)
            case .settle(let token, _) where settle:
                queue += session.handle(.settled(token: token), at: clock)
            default: break
            }
        }
        return all
    }

    /// He types or says `words`. With `settle: false` the placing phase stays to be looked at.
    @discardableResult
    mutating func say(_ words: String, settle: Bool = true) async -> [Session.Effect] {
        _ = session.handle(.startListening(voice: false), at: clock)
        clock = clock.addingTimeInterval(1)
        return await send(.finish(words), settle: settle)
    }

    func titles(_ state: ThingState = .open) -> [String] { session.state.things.filter { $0.state == state }.map(\.title) }
    func thing(_ title: String) -> Thing? { session.state.things.first { $0.title == title } }
}
