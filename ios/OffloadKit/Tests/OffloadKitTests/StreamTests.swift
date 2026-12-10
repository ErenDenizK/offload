import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

// Streaming, stage 1 of the speed study: the same turn, read from events; the first tool's name early;
// nothing applied before the end.

private func turnCall(_ words: String, _ state: OffloadState = OffloadState()) -> Session.AssistCall {
    Session.AssistCall(token: 1, heldID: 1, words: words, conversation: Conversation(id: "a1"), state: state, now: saturday)
}

private var streaming: AgentConfig {
    var c = AgentConfig()
    c.streaming = true
    c.quietEnd = false   // these turns are scripted as two requests: an add, then a say
    return c
}

private var loud: AgentConfig {
    var c = AgentConfig()
    c.quietEnd = false
    return c
}

/// A whole answer as the server-sent events the API streams for it (event names and payload shapes from the
/// `claude-api` skill): text and tool input arrive in several deltas, with a ping between blocks.
func events(_ r: HTTPResponse, crlf: Bool = false) -> Data {
    guard case .object(let m)? = JSONValue.parse(r.body), case .array(let content)? = m["content"],
          case .object(let usage)? = m["usage"] else { return Data() }
    var out: [(String, JSONValue)] = []
    var start = m
    start["content"] = .array([])
    start["stop_reason"] = .null
    var startUsage = usage
    startUsage["output_tokens"] = .number(1)
    start["usage"] = .object(startUsage)
    out.append(("message_start", .object(["type": .string("message_start"), "message": .object(start)])))
    func halves(_ s: String) -> [String] {
        let a = Array(s), k = a.count / 3
        return k == 0 ? [s] : [String(a[..<k]), String(a[k..<(2 * k)]), String(a[(2 * k)...])]
    }
    for (i, b) in content.enumerated() {
        guard case .object(let o) = b else { continue }
        let idx = JSONValue.number(Double(i))
        func delta(_ d: [String: JSONValue]) { out.append(("content_block_delta", .object(["type": .string("content_block_delta"), "index": idx, "delta": .object(d)]))) }
        func blockStart(_ cb: [String: JSONValue]) { out.append(("content_block_start", .object(["type": .string("content_block_start"), "index": idx, "content_block": .object(cb)]))) }
        switch o["type"] {
        case .string("thinking")?:
            blockStart(["type": .string("thinking"), "thinking": .string("")])
            if case .string(let s)? = o["signature"] { delta(["type": .string("signature_delta"), "signature": .string(s)]) }
        case .string("text")?:
            blockStart(["type": .string("text"), "text": .string("")])
            if case .string(let s)? = o["text"] { for p in halves(s) { delta(["type": .string("text_delta"), "text": .string(p)]) } }
        case .string("tool_use")?:
            var cb = o
            cb["input"] = .object([:])
            blockStart(cb)
            let input = String(decoding: Agent.encode(o["input"] ?? .object([:])), as: UTF8.self)
            for p in halves(input) { delta(["type": .string("input_json_delta"), "partial_json": .string(p)]) }
        default: continue
        }
        out.append(("content_block_stop", .object(["type": .string("content_block_stop"), "index": idx])))
        out.append(("ping", .object(["type": .string("ping")])))
    }
    out.append(("message_delta", .object(["type": .string("message_delta"),
                                          "delta": .object(["stop_reason": m["stop_reason"] ?? .null, "stop_sequence": .null]),
                                          "usage": .object(["output_tokens": usage["output_tokens"] ?? .number(0)])])))
    out.append(("message_stop", .object(["type": .string("message_stop")])))
    let nl = crlf ? "\r\n" : "\n"
    return Data(out.map { "event: \($0.0)\(nl)data: " + String(decoding: Agent.encode($0.1), as: UTF8.self) + nl + nl }.joined().utf8)
}

/// Cut into pieces of `size` bytes, so lines, JSON and Turkish letters split anywhere.
func pieces(_ d: Data, _ size: Int) -> [Data] {
    stride(from: 0, to: d.count, by: size).map { d.subdata(in: $0..<min($0 + size, d.count)) }
}

/// Streams scripted answers piece by piece, on demand, and writes down when each piece goes out.
final class StreamingTransport: Transport, @unchecked Sendable {
    struct Reply {
        var status = 200
        var pieces: [Data]
        /// Thrown after the pieces instead of a clean end.
        var error: (any Error)?
    }
    private let lock = NSLock()
    private var replies: [Reply]
    private var requests: [HTTPRequest] = []
    private var log: [String] = []

    init(_ replies: [Reply]) { self.replies = replies }

    var seen: [HTTPRequest] { lock.withLock { requests } }
    var order: [String] { lock.withLock { log } }
    func note(_ s: String) { lock.withLock { log.append(s) } }

    func send(_ request: HTTPRequest) async throws(TransportError) -> HTTPResponse { throw .other("streaming only") }

    func stream(_ request: HTTPRequest) async throws(TransportError) -> HTTPStream {
        let reply: Reply? = lock.withLock {
            requests.append(request)
            return replies.isEmpty ? nil : replies.removeFirst()
        }
        guard let reply else { throw .other("no scripted answer") }
        let state = Cursor(reply)
        return HTTPStream(status: reply.status, chunks: AsyncThrowingStream(unfolding: { [self] in
            let (piece, k) = try state.next()
            if piece != nil { note("piece \(k)") }
            return piece
        }))
    }

    private final class Cursor: @unchecked Sendable {
        let reply: Reply
        var k = 0
        let lock = NSLock()
        init(_ r: Reply) { reply = r }
        func next() throws -> (Data?, Int) {
            try lock.withLock {
                defer { k += 1 }
                if k < reply.pieces.count { return (reply.pieces[k], k) }
                if k == reply.pieces.count, let e = reply.error { throw e }
                return (nil, k)
            }
        }
    }
}

private final class Box<T: Sendable>: @unchecked Sendable {
    private let lock = NSLock()
    private var items: [T] = []
    func add(_ x: T) { lock.lock(); items.append(x); lock.unlock() }
    var all: [T] { lock.lock(); defer { lock.unlock() }; return items }
}

private let addThenSay: [HTTPResponse] = [
    answer([text("Bakıyorum."), use("add", #"{"title":"Şükrü'yü ara","day":"2026-11-29","span":"yarın Şükrü'yü ara"}"#, id: "tu_1")]),
    answer([use("say", #"{"text":"Şükrü'yü yarına koydum, öğleden sonra hatırlatırım."}"#, id: "tu_2")]),
]

@Test func streamingIsOffByDefaultAndOnlyAddsStreamToTheBody() async {
    #expect(AgentConfig().streaming == false)
    let plain = FakeTransport([[text("Buradayım.")]]), streamed = FakeTransport([[text("Buradayım.")]])
    _ = await Agent(transport: plain).turn(turnCall("merhaba"), key: "k")
    _ = await Agent(transport: streamed, config: streaming).turn(turnCall("merhaba"), key: "k")
    #expect(plain.body(0)["stream"] == nil && streamed.body(0)["stream"] == .bool(true))
    var a = plain.body(0), b = streamed.body(0)
    a["stream"] = nil; b["stream"] = nil
    #expect(a == b, "nothing else changes: the cached prefix is the same")
}

@Test(arguments: [1, 3, 7, 64, 100_000])
func aStreamedTurnIsTheSameTurnAsAWholeOne(_ size: Int) async throws {
    let state = try fakeDay()
    let whole = FakeTransport(addThenSay.map { .response($0) })
    let one = await Agent(transport: whole, config: loud).turn(turnCall("yarın Şükrü'yü ara", state), key: "k")
    for crlf in [false, true] {
        let t = StreamingTransport(addThenSay.map { .init(pieces: pieces(events($0, crlf: crlf), size)) })
        let two = await Agent(transport: t, config: streaming).turn(turnCall("yarın Şükrü'yü ara", state), key: "k")
        #expect(two == one, "same conversation, outcome, usage and applied operations")
        #expect(t.seen.count == 2)
        guard case .object(let o)? = JSONValue.parse(t.seen[1].body ?? Data()) else { Issue.record("body"); continue }
        #expect(o["messages"] == whole.body(1)["messages"], "the rebuilt answer goes back to the model byte for byte as the whole one")
    }
    #expect(one.applied.count == 1 && one.outcome == .success(.reply("Şükrü'yü yarına koydum, öğleden sonra hatırlatırım.")))
}

@Test func aStreamThatIsNotAStreamIsReadWhole() async throws {
    // A transport without streaming (the default `stream`) hands back the whole JSON answer: the turn is the same.
    let a = await Agent(transport: FakeTransport(addThenSay.map { .response($0) }), config: loud).turn(turnCall("yarın Şükrü'yü ara", try fakeDay()), key: "k")
    let b = await Agent(transport: FakeTransport(addThenSay.map { .response($0) }), config: streaming).turn(turnCall("yarın Şükrü'yü ara", try fakeDay()), key: "k")
    #expect(a == b)
}

@Test func theFirstToolsNameIsToldOnceAsSoonAsItsBlockStarts() async throws {
    let t = StreamingTransport(addThenSay.map { .init(pieces: pieces(events($0), 16)) })
    var agent = Agent(transport: t, config: streaming)
    let seen = Box<ToolSeen>(), entries = Box<DeveloperLogEntry>()
    agent.firstToolSeen = { s in seen.add(s); t.note("tool \(s.name)") }
    agent.developerLog = { entries.add($0) }
    let ticks = Box<Int>()
    agent.clock = { ticks.add(1); return Double(ticks.all.count) / 100 }
    let r = await agent.turn(turnCall("yarın Şükrü'yü ara", try fakeDay()), key: "k")
    #expect(seen.all == [ToolSeen(turn: "held-1", name: "add", round: 1)], "once per turn, not again for say")
    let order = t.order
    let told = try #require(order.firstIndex(of: "tool add"))
    #expect(told < order.firstIndex(of: "piece \(pieces(events(addThenSay[0]), 16).count - 1)")!, "told before the first answer has fully arrived")
    #expect(r.applied.count == 1)
    // Timings for the eval harness and the device log.
    let e = entries.all
    #expect(e.count == 2)
    for x in e {
        let first = try #require(x.firstEventMs)
        #expect(first <= x.latencyMs)
    }
    #expect(e[0].firstToolMs != nil && e[0].firstToolMs! >= e[0].firstEventMs! && e[0].firstToolMs! <= e[0].latencyMs)
    #expect(e[1].firstToolMs == nil, "only the turn's first tool")
    #expect(e[0].responseBody.flatMap { JSONValue.parse(Data($0.utf8)) } == JSONValue.parse(addThenSay[0].body), "the log keeps the rebuilt answer")
    // Not streamed: no first-event timings, and no tool told early.
    var plain = Agent(transport: FakeTransport(addThenSay.map { .response($0) }), config: loud)
    let quiet = Box<ToolSeen>(), plainEntries = Box<DeveloperLogEntry>()
    plain.firstToolSeen = { quiet.add($0) }
    plain.developerLog = { plainEntries.add($0) }
    _ = await plain.turn(turnCall("yarın Şükrü'yü ara", try fakeDay()), key: "k")
    #expect(quiet.all.isEmpty && plainEntries.all.allSatisfy { $0.firstEventMs == nil && $0.firstToolMs == nil })
}

@Test func aBrokenStreamFailsCalmlyAndAppliesNothing() async throws {
    let full = events(addThenSay[0])
    let cut = full.subdata(in: 0..<(full.count * 2 / 3))
    let overloaded = Data(#"event: message_start\#ndata: {"type":"message_start","message":{"id":"m","type":"message","role":"assistant","content":[],"stop_reason":null,"usage":{"input_tokens":1,"output_tokens":1}}}\#n\#nevent: error\#ndata: {"type":"error","error":{"type":"overloaded_error","message":"Overloaded"}}\#n\#n"#.utf8)
    let cases: [(StreamingTransport.Reply, InterpretFailure)] = [
        (.init(pieces: pieces(overloaded, 5)), .overloaded),
        (.init(pieces: pieces(cut, 9)), .offline),                                       // the server closed before message_stop
        (.init(pieces: pieces(cut, 9), error: TransportError.offline), .offline),        // the connection dropped
        (.init(pieces: pieces(cut, 9), error: TransportError.timeout), .timeout),
        (.init(pieces: pieces(cut, 9), error: CancellationError()), .offline),           // the turn's task was cancelled
        (.init(status: 429, pieces: [Agent.encode(json(#"{"type":"error","error":{"type":"rate_limit_error","message":"x"}}"#))]), .rateLimited(retryAfter: nil)),
    ]
    for (reply, expected) in cases {
        let r = await Agent(transport: StreamingTransport([reply]), config: streaming).turn(turnCall("yarın Şükrü'yü ara", try fakeDay()), key: "k")
        #expect(r.outcome == .failure(expected))
        #expect(r.applied.isEmpty && r.conversation.messages.count == 1, "no partial answer reaches the conversation")
    }
}

@Test func aTurnThatBreaksInItsSecondRequestChangesNothingAndHoldsHisWords() async throws {
    let t = StreamingTransport([.init(pieces: pieces(events(addThenSay[0]), 11)),
                                .init(pieces: pieces(events(addThenSay[1]), 11).dropLast(3).map { $0 }, error: TransportError.offline)])
    var rig = Rig(try fakeDay())
    rig.agent = Agent(transport: t, config: streaming)
    let before = rig.session.state
    await rig.say("yarın Şükrü'yü ara")
    #expect(rig.session.state == before, "the first request's add was on the working copy only")
    guard case .held(let words, .offline) = rig.session.phase else { Issue.record("held: \(rig.session.phase)"); return }
    #expect(words == "yarın Şükrü'yü ara" && rig.session.queue.first?.text == "yarın Şükrü'yü ara")
}

/// The cases' scripted answers, streamed as events.
private struct ScriptedEvents: Transport {
    let base: ScriptedTransport
    func send(_ request: HTTPRequest) async throws(TransportError) -> HTTPResponse { try await base.send(request) }
    func stream(_ request: HTTPRequest) async throws(TransportError) -> HTTPStream {
        let whole = try await base.send(request)
        let all = pieces(events(whole), 13)
        return HTTPStream(status: 200, chunks: AsyncThrowingStream { c in all.forEach { c.yield($0) }; c.finish() })
    }
}

@Test func theEvalHarnessPrintsStreamTimingsAndStopsAtASpendCap() async throws {
    let line = #"{"id":"s1","now":"2026-11-30 10:00","things":[],"steps":[{"say":"süt al","end":"reply","changes":true}],"script":[[{"type":"tool_use","name":"add","input":{"title":"Süt al"}},{"type":"tool_use","name":"say","input":{"text":"Süt listede."}}]],"expect":{"added":1}}"#
    let cases = EvalRunner.load(line + "\n" + line.replacingOccurrences(of: "\"s1\"", with: "\"s2\""))
    var config = AgentConfig()
    config.streaming = true
    let ticks = Box<Int>()
    let clock: @Sendable () -> TimeInterval = { ticks.add(1); return Double(ticks.all.count) / 1000 }
    let card = await EvalRunner.run(cases, key: "fake", live: ScriptedEvents(base: ScriptedTransport(cases[0].script!)), config: config, clock: clock)
    #expect(card.cases[0].pass && card.cases[0].usage.output == 200, "the meter reads the streamed answer's usage")
    let first = try #require(card.firstEvent), tool = try #require(card.firstTool), total = try #require(card.request)
    #expect(first.count == 1 && tool.count == 1 && total.count == 1, "the second case ran out of script: no timings from a failed request")
    #expect(first.p50Ms <= tool.p50Ms && tool.p50Ms <= total.p50Ms)
    #expect(card.text.contains("streamed: first event p50"))
    // Not streamed: no stream line.
    #expect(await EvalRunner.run(cases).firstEvent == nil)
    // The cap: past it no more runs start; the rest is skipped and the card says so.
    let capped = await EvalRunner.run(cases, maxCostUSD: 0.000_001)
    #expect(capped.cases.map(\.skipped) == [false, true] && capped.stoppedAtCapUSD == 0.000_001)
    #expect(capped.text.contains("stopped at the spend cap"))
}
