import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

// Speed ladder rung e: the cache warm-up. It asks for no answer, carries exactly the prefix of a real
// request, is sent at most once per `Agent.warmInterval` per prefix, and changes nothing but the usage meter.

/// What the API answers a `max_tokens: 0` request (claude-api reference, "Pre-warming the cache").
private func warmAnswer(write: Int = 5300, read: Int = 0) -> HTTPResponse {
    let body: JSONValue = .object([
        "id": .string("msg_warm"), "type": .string("message"), "role": .string("assistant"), "model": .string("claude-haiku-5-5"),
        "content": .array([]), "stop_reason": .string("max_tokens"), "stop_sequence": .null,
        "usage": .object(["input_tokens": .number(4), "output_tokens": .number(0),
                          "cache_creation_input_tokens": .number(Double(write)), "cache_read_input_tokens": .number(Double(read))]),
    ])
    return HTTPResponse(status: 200, headers: [:], body: Agent.encode(body))
}

private var warming: AgentConfig {
    var c = AgentConfig()
    c.warmCache = true
    return c
}

/// An agent with a warmth of its own, so tests running side by side do not see each other's requests.
private func agent(_ t: FakeTransport, _ config: AgentConfig = warming) -> Agent {
    var a = Agent(transport: t, config: config)
    a.warmth = CacheWarmth()
    return a
}

private let t0 = date("2026-12-10", "09:00")

private func turnCall(_ words: String) -> Session.AssistCall {
    Session.AssistCall(token: 1, heldID: 1, words: words, conversation: Conversation(id: "a1"), state: OffloadState(), now: saturday)
}

@Test func warmingIsOffByDefaultAndThenSendsNothing() async {
    #expect(AgentConfig().warmCache == false)
    let t = FakeTransport([.response(warmAnswer())])
    #expect(await agent(t, AgentConfig()).warm(key: "k", at: t0) == .skipped)
    #expect(t.seen.isEmpty)
    // No key: nothing to send with.
    #expect(await agent(t).warm(key: nil, at: t0) == .skipped)
    #expect(await agent(t).warm(key: "", at: t0) == .skipped)
    #expect(t.seen.isEmpty)
}

@Test func theWarmBodyAsksForNoAnswerAndIsWhatTheReferenceDocuments() throws {
    var config = warming
    config.streaming = true
    guard case .object(let warm) = Agent.warmBody(config: config) else { Issue.record("not an object"); return }
    #expect(warm["max_tokens"] == .number(0))
    // Not automatic caching (it would key an entry to the placeholder), and never a stream.
    #expect(warm["cache_control"] == nil && warm["stream"] == nil)
    #expect(warm["tool_choice"] == json(#"{"type":"auto"}"#))
    #expect(warm["messages"] == json(#"[{"role":"user","content":"warmup"}]"#))
    // The breakpoint sits where the real request has it: on the one system block.
    guard case .array(let system)? = warm["system"], system.count == 1, case .object(let block) = system[0] else { Issue.record("system"); return }
    #expect(block["cache_control"] == json(#"{"type":"ephemeral"}"#))
    #expect(Set(warm.keys) == ["model", "max_tokens", "tools", "tool_choice", "system", "messages", "output_config"])
}

@Test func theWarmBodysPrefixIsByteForByteARealRequests() throws {
    var conv = Conversation(id: "a1")
    conv.begin(turnCall("yarın süt al"), language: .turkish)
    for language in [AppLanguage.turkish, .english] {
        for reminders in [false, true] {
            for memory in [false, true] {
                for thinking in [true, false] {
                    var config = warming
                    config.language = language; config.reminders = reminders; config.memory = memory
                    config.models.agent.thinking = thinking
                    let real = Agent.encode(Agent.body(conv, config: config)), warm = Agent.encode(Agent.warmBody(config: config))
                    // Keys are sorted, so everything from "model" on (model, output_config, system, thinking,
                    // tool_choice, tools) is one run of bytes at the end of both bodies: it must be the same run.
                    let mark = Data(#""model":"#.utf8)
                    let r = try #require(real.range(of: mark)), w = try #require(warm.range(of: mark))
                    #expect(real[r.lowerBound...] == warm[w.lowerBound...], "\(language) reminders \(reminders) memory \(memory) thinking \(thinking)")
                    #expect(warm[w.lowerBound...].count > 15_000, "the run holds the tools and the system text")
                }
            }
        }
    }
    // Streaming adds one key to the real body in the middle of that run; every part of the prefix is still the same.
    var config = warming
    config.streaming = true
    guard case .object(let real) = Agent.body(conv, config: config), case .object(let warm) = Agent.warmBody(config: config) else { return }
    for k in ["model", "tools", "system", "output_config", "tool_choice"] { #expect(Agent.encode(real[k]!) == Agent.encode(warm[k]!), "\(k)") }
}

@Test func aWarmGoesOverEitherConnectionWithItsOwnCredential() async throws {
    let direct = FakeTransport([.response(warmAnswer())])
    #expect(await agent(direct).warm(key: "sk-test", at: t0) == .sent(Usage(input: 4, output: 0, cacheWrite: 5300, cacheRead: 0)))
    let d = try #require(direct.seen.first)
    #expect(d.url.absoluteString == "https://api.anthropic.com/v1/messages" && d.method == "POST")
    #expect(d.headers["x-api-key"] == "sk-test" && d.headers["offload-install-token"] == nil)
    #expect(d.body == Agent.encode(Agent.warmBody(config: warming)))

    var config = warming
    config.connection = .relay(baseURL: URL(string: "https://relay.example")!)
    let relay = FakeTransport([.response(warmAnswer())])
    #expect(await agent(relay, config).warm(key: "ofl_token", at: t0) != .skipped)
    let r = try #require(relay.seen.first)
    #expect(r.url.absoluteString == "https://relay.example/v1/messages")
    #expect(r.headers["offload-install-token"] == "ofl_token" && r.headers["x-api-key"] == nil)
    #expect(r.body == d.body, "the relay gets the same bytes as the API would")
}

@Test func aPrefixIsWarmedAtMostOncePerInterval() async {
    let t = FakeTransport([.response(warmAnswer()), .response(warmAnswer(write: 0, read: 5300)), .response(warmAnswer())])
    let a = agent(t)
    #expect(Agent.warmInterval == 240, "a minute under the five-minute cache")
    #expect(await a.warm(key: "k", at: t0) != .skipped)
    #expect(await a.warm(key: "k", at: t0.addingTimeInterval(1)) == .skipped)
    #expect(await a.warm(key: "k", at: t0.addingTimeInterval(239)) == .skipped)
    #expect(t.seen.count == 1)
    #expect(await a.warm(key: "k", at: t0.addingTimeInterval(240)) == .sent(Usage(input: 4, output: 0, cacheWrite: 0, cacheRead: 5300)))
    #expect(t.seen.count == 2)
    // Another prefix (the other language's system text) has its own time.
    var english = a
    english.config.language = .english
    #expect(await english.warm(key: "k", at: t0.addingTimeInterval(241)) != .skipped)
    #expect(t.seen.count == 3)
}

@Test func twoCallsAtOnceSendOneWarm() async {
    let t = FakeTransport([.response(warmAnswer()), .response(warmAnswer())])
    let a = agent(t)
    async let one = a.warm(key: "k", at: t0), two = a.warm(key: "k", at: t0)
    let both = await [one, two]
    #expect(both.filter { $0 == .skipped }.count == 1 && t.seen.count == 1)
}

@Test func aFailedWarmIsReportedForTheLogAndNotRepeated() async {
    let t = FakeTransport([.failure(.offline), .response(errorResponse(429, type: "rate_limit_error")), .response(warmAnswer())])
    let a = agent(t)
    #expect(await a.warm(key: "k", at: t0) == .failed(.offline))
    #expect(await a.warm(key: "k", at: t0.addingTimeInterval(10)) == .skipped, "no retry on the next tap")
    #expect(await a.warm(key: "k", at: t0.addingTimeInterval(300)) == .failed(.rateLimited(retryAfter: nil)))
    #expect(t.seen.count == 2)
}

@Test func aRealRequestCountsAsWarmOnlyWhileTheFlagIsOn() async {
    let script: [JSONValue] = [use("add", #"{"title":"Süt al"}"#)]
    let t = FakeTransport([.response(answer(script)), .response(warmAnswer())])
    let a = agent(t)
    _ = await a.turn(turnCall("süt al"), key: "k")
    #expect(await a.warm(key: "k") == .skipped, "his own request just sent the prefix")
    #expect(await a.warm(key: "k", at: Date().addingTimeInterval(300)) != .skipped)
    #expect(t.seen.count == 2)
    // Off: a turn notes nothing.
    let off = agent(FakeTransport([.response(answer(script))]), AgentConfig())
    _ = await off.turn(turnCall("süt al"), key: "k")
    #expect(off.warmth.claim(Agent.prefix(off.config, key: "k"), at: Date(), interval: Agent.warmInterval))
}

@Test func aWarmChangesNothingOfTheSessionButTheMeter() async throws {
    var rig = Rig(try fakeDay(), script: [[use("add", #"{"title":"Süt al"}"#)]])
    rig.agent.config.warmCache = true
    rig.agent.warmth = CacheWarmth()
    await rig.say("süt al", settle: false)
    let before = rig.session
    let seen = rig.transport.seen.count
    rig.transport.add([.response(warmAnswer())])
    // The agent's part: no Session goes in, none comes out.
    guard case .sent(let u) = await rig.agent.warm(key: rig.key, at: Date().addingTimeInterval(600)) else { Issue.record("not sent"); return }
    #expect(rig.transport.seen.count == seen + 1)
    // The meter's part.
    let effects = rig.session.handle(.warmed(u), at: rig.clock)
    #expect(effects == [.persist])
    #expect(rig.session.usage.calls == before.usage.calls + 1)
    #expect(rig.session.usage.total.cacheWrite == before.usage.total.cacheWrite + 5300)
    #expect(abs(rig.session.usage.totalCostUSD - before.usage.totalCostUSD - rig.session.pricing.cost(u)) < 1e-12)
    #expect(rig.session.phase == before.phase && rig.session.state == before.state && rig.session.queue == before.queue)
    #expect(rig.session.conversation == before.conversation && rig.session.trace == before.trace && rig.session.log == before.log)
    #expect(rig.session.canUndo == before.canUndo && rig.session.line == before.line)
}

/// Answers a warm-up as the API does and everything else from the cases' script, streamed or whole.
private struct WarmingScript: Transport {
    let base: ScriptedTransport
    let warms = Counter()
    final class Counter: @unchecked Sendable {
        private let lock = NSLock()
        private var n = 0
        func add() { lock.withLock { n += 1 } }
        var count: Int { lock.withLock { n } }
    }
    func send(_ request: HTTPRequest) async throws(TransportError) -> HTTPResponse {
        if let b = request.body, case .object(let o)? = JSONValue.parse(b), o["max_tokens"] == .number(0) { warms.add(); return warmAnswer() }
        return try await base.send(request)
    }
    func stream(_ request: HTTPRequest) async throws(TransportError) -> HTTPStream {
        let whole = try await base.send(request)
        let all = events(whole)
        return HTTPStream(status: 200, chunks: AsyncThrowingStream { c in c.yield(all); c.finish() })
    }
}

@Test func theEvalHarnessWarmsBeforeEachRunAndReportsTheFirstRequest() async throws {
    let line = #"{"id":"s1","now":"2026-11-30 10:00","things":[],"steps":[{"say":"süt al","end":"reply","changes":true}],"script":[[{"type":"tool_use","name":"add","input":{"title":"Süt al"}},{"type":"tool_use","name":"say","input":{"text":"Süt listede."}}]],"expect":{"added":1}}"#
    let cases = EvalRunner.load(line + "\n" + line.replacingOccurrences(of: "\"s1\"", with: "\"s2\""))
    var config = warming
    config.streaming = true
    let live = WarmingScript(base: ScriptedTransport(cases[0].script! + cases[0].script!))
    let card = await EvalRunner.run(cases, key: "fake", live: live, config: config)
    #expect(card.passed == 2)
    // The two cases share a prefix and run back to back: one warm-up, then the interval holds the second.
    let warm = try #require(card.warm)
    #expect(warm.sent == 1 && warm.skipped == 1 && warm.failed == 0 && live.warms.count == 1)
    #expect(warm.usage.cacheWrite == 5300 && warm.costUSD > 0)
    #expect(card.tokens.cacheWrite == 0, "the warm-up's tokens are kept apart from the cases'")
    #expect(card.firstRequestEvent?.count == 2 && card.firstRequestsCold == 0, "the scripted answers read 1500 tokens from the cache")
    #expect(card.text.contains("warm-ups: sent 1 failed 0 skipped 1") && card.text.contains("first request of each run: first event p50"))
    // Without the flag: no warm-up is sent and the card has no warm line.
    config.warmCache = false
    let plain = WarmingScript(base: ScriptedTransport(cases[0].script! + cases[0].script!))
    let off = await EvalRunner.run(cases, key: "fake", live: plain, config: config)
    #expect(off.warm == nil && plain.warms.count == 0 && !off.text.contains("warm-ups"))
}
