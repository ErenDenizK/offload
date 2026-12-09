import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

private let t0 = date("2026-11-28", "12:40")
private let addMilk: [JSONValue] = [use("add", #"{"title":"Süt al"}"#), use("say", #"{"text":"Süt listede."}"#)]

// MARK: - Privacy and the ring

@Test func noWordsAreStoredByDefault() async throws {
    var rig = Rig(script: [addMilk])
    await rig.say("çamaşırları asmam lazım")
    let r = try #require(rig.session.trace.records.first)
    #expect(r.text == nil && r.textLength == 23)
    #expect(r.textHash == TraceLog.hash("çamaşırları asmam lazım", salt: rig.session.trace.salt))
    let stored = String(data: try JSONEncoder().encode(rig.session.trace), encoding: .utf8)!
    #expect(!stored.contains("asmam"))
}

@Test func theDebugSwitchKeepsWordsAndTurningItOffErasesThem() async throws {
    var rig = Rig(script: [addMilk])
    rig.session.setTraceStoresText(true)
    await rig.say("süt al")
    #expect(rig.session.trace.records[0].text == "süt al")
    rig.session.setTraceStoresText(false)
    #expect(rig.session.trace.records[0].text == nil)
}

@Test func theSaltMakesHashesDifferPerInstall() {
    #expect(TraceLog.hash("süt al", salt: "a") != TraceLog.hash("süt al", salt: "b"))
    #expect(TraceLog.hash("süt al", salt: "a") == TraceLog.hash("süt al", salt: "a"))
}

@Test func theLogIsARingCappedByCountAndSize() {
    var log = TraceLog(salt: "x")
    for i in 0..<(TraceLog.maxRecords + 25) { log.begin("u\(i)", words: "w", at: t0, versions: ["v"]) }
    #expect(log.records.count == TraceLog.maxRecords && log.records.first?.utterance == "u25")
    var big = TraceLog(salt: "x", storesText: true)
    let long = String(repeating: "a", count: 4000)
    for i in 0..<200 { big.begin("u\(i)", words: long, at: t0, versions: ["v"]) }
    #expect(((try? JSONEncoder().encode(big.records))?.count ?? .max) <= TraceLog.maxBytes)
    #expect(big.records.last?.utterance == "u199")
}

@Test(arguments: [("süt almam lazım", "tr"), ("meeting yarın 3 pm", "mixed"), ("call mom tomorrow", "en"), ("Duş", "tr")])
func languageGuess(_ words: String, _ expected: String) {
    #expect(TraceLog.language(words) == expected)
}

// MARK: - What a turn leaves in the trace

@Test func aTurnIsRecordedWithItsToolsErrorsRequestsAndTokens() async throws {
    var rig = Rig(try fakeDay(), script: [
        [use("add", #"{"title":"Duş al"}"#)],
        [use("move", #"{"id":"n2","day":"2026-11-29"}"#), use("say", #"{"text":"Duş yarına geçti."}"#)],
    ])
    await rig.say("duşu yarına al")
    let r = try #require(rig.session.trace.records.first)
    #expect(r.utterance == "held-1" && r.route == "agent" && r.promptVersions == [PromptVersions.agent(reminders: false)])
    #expect(r.ops == ["move": 1] && r.rejections == ["similar_exists"] && r.tools == ["add": 1, "move": 1, "say": 1])
    #expect(r.model == "claude-sonnet-5-5" && r.effort == "medium")
    #expect(r.calls.count == 2 && r.calls.allSatisfy { $0.path == "agent" && $0.costUSD > 0 })
    #expect(r.calls.reduce(0) { $0 + $1.latencyMs } == 2000, "one latency for the turn, shared over its requests")
    #expect(rig.session.usage.calls == 2, "usage is summed over the turn's requests")
    #expect(abs(rig.session.usage.totalCostUSD - 2 * Pricing.sonnet.cost(Usage(input: 1800, output: 220))) < 1e-12)
}

@Test func anUndoSoonAfterIsTheWrongIntentSignal() async throws {
    var rig = Rig(script: [addMilk])
    await rig.say("süt")
    rig.clock = rig.clock.addingTimeInterval(30)
    _ = rig.session.handle(.undo, at: rig.clock)
    #expect(rig.session.trace.records[0].undoneAfter == 30)
    var late = Rig(script: [addMilk])
    await late.say("süt")
    _ = late.session.handle(.undo, at: late.clock.addingTimeInterval(600))
    #expect(late.session.trace.records[0].undoneAfter == nil)
}

@Test func failuresAreRecordedAndTheTraceSurvivesStorage() async throws {
    var rig = Rig()
    rig.transport.add([.failure(.offline)])
    await rig.say("x")
    #expect(rig.session.trace.records[0].error == "offline")
    let back = try JSONDecoder().decode(Snapshot.self, from: try JSONEncoder().encode(rig.session.snapshot))
    #expect(back.trace == rig.session.trace && Session(back).trace.salt == rig.session.trace.salt)
}

// MARK: - The report

private func record(_ i: Int, day d: String, ops: [String: Int], rejections: [String] = [], undone: Bool = false, ms: Int, cost: Double,
                    proposal: String? = nil, error: String? = nil) -> TraceRecord {
    var r = TraceRecord(at: date(d, "10:00"), utterance: "u\(i)", promptVersions: ["agent-1"], language: "tr", textLength: 3, textHash: "h")
    r.route = "agent"
    r.ops = ops
    r.rejections = rejections
    r.undoneAfter = undone ? 10 : nil
    r.proposal = proposal
    r.error = error
    r.calls = [.init(path: "agent", latencyMs: ms, usage: Usage(input: 100, output: 10, cacheWrite: 0, cacheRead: 50), costUSD: cost)]
    return r
}

@Test func theReportMaths() {
    let records = [
        record(1, day: "2026-11-27", ops: ["add": 1], rejections: ["unknown_id"], ms: 900, cost: 0.001),
        record(2, day: "2026-11-27", ops: [:], ms: 3000, cost: 0.002, proposal: "accepted"),
        record(3, day: "2026-11-28", ops: ["move": 1], rejections: ["unknown_id", "day_in_past"], undone: true, ms: 1100, cost: 0.001),
        record(4, day: "2026-11-28", ops: ["add": 2], ms: 1000, cost: 0.001, proposal: "declined"),
        record(5, day: "2026-11-28", ops: [:], ms: 1200, cost: 0.001, error: "offline"),
    ]
    let r = TraceReport.make(records)
    #expect(r.utterances == 5)
    #expect(r.assistantShare == 0.2, "one turn changed nothing (talk)")
    #expect(r.rejectionRate == 0.4)
    #expect(r.topRejections == ["unknown_id": 2, "day_in_past": 1])
    #expect(r.undoRate == 1.0 / 3.0)  // 3 turns changed something, 1 undone soon
    #expect(r.proposals == ["accepted": 1, "declined": 1] && r.errors == ["offline": 1])
    #expect(r.latencyP50Ms == 1100 && r.latencyP95Ms == 3000)
    #expect(r.tokens == Usage(input: 500, output: 50, cacheWrite: 0, cacheRead: 250))
    #expect(abs(r.costUSD - 0.006) < 1e-12)
    #expect(r.days.map(\.day) == ["2026-11-27", "2026-11-28"])
    #expect(r.days[1].utterances == 3 && r.days[1].withRejections == 1 && r.days[1].undoneSoon == 1 && r.days[0].toAssistant == 1)
    #expect(TraceReport.make([]).latencyP50Ms == 0)
    guard case .object(let o)? = JSONValue.parse(r.json) else { Issue.record(); return }
    #expect(o["utterances"] == .number(5))
}

@Test func percentilesAreNearestRank() {
    #expect(TraceReport.percentile([1, 2, 3, 4, 5, 6, 7, 8, 9, 10], 0.5) == 5)
    #expect(TraceReport.percentile([1, 2, 3, 4, 5, 6, 7, 8, 9, 10], 0.95) == 10)
    #expect(TraceReport.percentile([7], 0.95) == 7)
}
