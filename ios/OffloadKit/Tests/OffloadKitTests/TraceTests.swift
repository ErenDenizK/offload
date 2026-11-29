import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

private let t0 = date("2026-11-28", "12:40")

private func call(_ effects: [Session.Effect]) -> Session.Call? {
    for e in effects { if case .interpret(let c) = e { return c } }
    return nil
}

private func say(_ s: inout Session, _ words: String, _ answer: String, sent: Date = t0, back: Date = t0.addingTimeInterval(1.5)) throws {
    _ = s.handle(.startListening(voice: true), at: sent)
    let c = try #require(call(s.handle(.finish(words), at: sent)))
    _ = s.handle(.interpreted(token: c.token, Interpreter.parse(message(answer, input: 1000, output: 100, cacheRead: 1500))), at: back)
}

// MARK: - Privacy and the ring

@Test func noWordsAreStoredByDefault() throws {
    var s = Session()
    try say(&s, "çamaşırları asmam lazım", #"{"route":"place","why":"unsure","ops":[{"op":"add","title":"Çamaşırları as"}]}"#)
    let r = try #require(s.trace.records.first)
    #expect(r.text == nil)
    #expect(r.textLength == 23)
    #expect(r.textHash == TraceLog.hash("çamaşırları asmam lazım", salt: s.trace.salt))
    // The stored trace has no trace of the words.
    let stored = String(data: try JSONEncoder().encode(s.trace), encoding: .utf8)!
    #expect(!stored.contains("asmam"))
}

@Test func theDebugSwitchKeepsWordsAndTurningItOffErasesThem() throws {
    var s = Session()
    s.setTraceStoresText(true)
    try say(&s, "süt al", #"{"route":"place","why":"unsure","ops":[{"op":"add","title":"Süt al"}]}"#)
    #expect(s.trace.records[0].text == "süt al")
    s.setTraceStoresText(false)
    #expect(s.trace.records[0].text == nil)
}

@Test func theSaltMakesHashesDifferPerInstall() {
    #expect(TraceLog.hash("süt al", salt: "a") != TraceLog.hash("süt al", salt: "b"))
    #expect(TraceLog.hash("süt al", salt: "a") == TraceLog.hash("süt al", salt: "a"))
}

@Test func theLogIsARingCappedByCountAndSize() {
    var log = TraceLog(salt: "x")
    for i in 0..<(TraceLog.maxRecords + 25) { log.begin("u\(i)", words: "w", at: t0, versions: ["v"]) }
    #expect(log.records.count == TraceLog.maxRecords)
    #expect(log.records.first?.utterance == "u25")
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

// MARK: - What gets recorded

@Test func aPlacingIsRecordedWithRouteOpsRejectionsLatencyAndTokens() throws {
    var s = Session()
    let answer = #"{"route":"place","why":"unsure","ops":[{"op":"add","title":"Gym","day":"2026-11-28","time":"19:00","when_said":"akşam 7'de"},{"op":"close","id":"n9"},{"op":"explode"},{"op":"say","text":"Tuttum."}]}"#
    try say(&s, "akşam 7'de gym with Ece", answer)
    let r = try #require(s.trace.records.first)
    #expect(r.route == "place")
    #expect(r.ops == ["add": 1, "close": 1, "say": 1])
    #expect(r.rejections.sorted() == ["unknownID", "unknownOp"])
    #expect(r.dates.resolved == 1 && r.dates.disagreed == 0)
    #expect(r.calls.count == 1)
    #expect(r.calls[0].latencyMs == 1500)
    #expect(r.calls[0].usage == Usage(input: 1000, output: 100, cacheWrite: 0, cacheRead: 1500))
    #expect(r.promptVersions == [PromptVersions.fast])
    #expect(r.language == "mixed")
}

@Test func aDisagreementBetweenWordsAndValueIsCounted() throws {
    var s = Session()
    try say(&s, "in two days review", #"{"route":"place","why":"unsure","ops":[{"op":"add","title":"Review","day":"2026-12-02","when_said":"in two days"}]}"#)
    #expect(s.trace.records[0].dates.disagreed == 1)
    var t = Session()
    try say(&t, "kira ayın son günü", #"{"route":"place","why":"unsure","ops":[{"op":"add","title":"Kira","deadline":"2026-11-30","deadline_said":"ayın son günü"}]}"#)
    #expect(t.trace.records[0].dates.modelFallback == 1)
    var u = Session()
    try say(&u, "haftaya salı sunum", #"{"route":"place","why":"unsure","ops":[{"op":"add","title":"Sunum","day":"2026-12-01","when_said":"haftaya salı"}]}"#)
    #expect(u.trace.records[0].dates.ambiguous == 1)
}

@Test func anUndoSoonAfterIsTheWrongIntentSignal() throws {
    var s = Session()
    try say(&s, "süt", #"{"route":"place","why":"unsure","ops":[{"op":"add","title":"Süt al"}]}"#)
    _ = s.handle(.undo, at: t0.addingTimeInterval(20))
    #expect(s.trace.records[0].undoneAfter == 18.5)
    var late = Session()
    try say(&late, "süt", #"{"route":"place","why":"unsure","ops":[{"op":"add","title":"Süt al"}]}"#)
    _ = late.handle(.undo, at: t0.addingTimeInterval(600))
    #expect(late.trace.records[0].undoneAfter == nil)
}

@Test func failuresAndProposalsAreRecorded() throws {
    var s = Session()
    _ = s.handle(.startListening(voice: true), at: t0)
    let c = try #require(call(s.handle(.finish("x"), at: t0)))
    _ = s.handle(.interpreted(token: c.token, InterpretResult(.failure(.offline))), at: t0)
    #expect(s.trace.records[0].error == "offline")

    // The effect gate: shown, then declined.
    let start = Reducer.reduce(OffloadState(), [Op(.add(NewThing(title: "Rapor", deadline: Deadline(day: day("2026-11-29")), hours: 4)))], now: saturday).state
    var g = Session(Snapshot(state: start))
    try say(&g, "sinema", #"{"route":"place","why":"unsure","ops":[{"op":"add","title":"Sinema","kind":"fixed","day":"2026-11-28","time":"13:00","minutes":570}]}"#)
    #expect(g.trace.records[0].proposal == "shown")
    _ = g.handle(.decline, at: t0)
    #expect(g.trace.records[0].proposal == "declined")
}

@Test func theTraceSurvivesStorage() throws {
    var s = Session()
    try say(&s, "süt", #"{"route":"place","why":"unsure","ops":[{"op":"add","title":"Süt al"}]}"#)
    let back = try JSONDecoder().decode(Snapshot.self, from: try JSONEncoder().encode(s.snapshot))
    #expect(back.trace == s.trace)
    #expect(Session(back).trace.salt == s.trace.salt)
}

// MARK: - The report

private func record(_ i: Int, day d: String, route: String, rejections: [String] = [], undone: Bool = false, ms: Int, cost: Double,
                    proposal: String? = nil, error: String? = nil) -> TraceRecord {
    var r = TraceRecord(at: date(d, "10:00"), utterance: "u\(i)", promptVersions: ["fast-1"], language: "tr", textLength: 3, textHash: "h")
    r.route = route
    r.rejections = rejections
    r.undoneAfter = undone ? 10 : nil
    r.proposal = proposal
    r.error = error
    r.calls = [.init(path: "fast", latencyMs: ms, usage: Usage(input: 100, output: 10, cacheWrite: 0, cacheRead: 50), costUSD: cost)]
    return r
}

@Test func theReportMaths() {
    let records = [
        record(1, day: "2026-11-27", route: "place", rejections: ["unknownID"], ms: 900, cost: 0.001),
        record(2, day: "2026-11-27", route: "assistant", ms: 3000, cost: 0.002, proposal: "accepted"),
        record(3, day: "2026-11-28", route: "place", rejections: ["unknownID", "dayInPast"], undone: true, ms: 1100, cost: 0.001),
        record(4, day: "2026-11-28", route: "place", ms: 1000, cost: 0.001, proposal: "declined"),
        record(5, day: "2026-11-28", route: "place", ms: 1200, cost: 0.001, error: "offline"),
    ]
    let r = TraceReport.make(records)
    #expect(r.utterances == 5)
    #expect(r.assistantShare == 0.2)
    #expect(r.rejectionRate == 0.4)
    #expect(r.topRejections == ["unknownID": 2, "dayInPast": 1])
    #expect(r.undoRate == 1.0 / 3.0)  // 3 placed without an error, 1 undone soon
    #expect(r.proposals == ["accepted": 1, "declined": 1])
    #expect(r.errors == ["offline": 1])
    #expect(r.latencyP50Ms == 1100 && r.latencyP95Ms == 3000)
    #expect(r.tokens == Usage(input: 500, output: 50, cacheWrite: 0, cacheRead: 250))
    #expect(abs(r.costUSD - 0.006) < 1e-12)
    #expect(r.days.map(\.day) == ["2026-11-27", "2026-11-28"])
    #expect(r.days[1].utterances == 3 && r.days[1].withRejections == 1 && r.days[1].undoneSoon == 1)
    #expect(r.promptVersions == ["fast-1"])
    #expect(TraceReport.make([]).latencyP50Ms == 0)
    // The export is JSON with sorted keys.
    guard case .object(let o)? = JSONValue.parse(r.json) else { Issue.record(); return }
    #expect(o["utterances"] == .number(5))
}

@Test func percentilesAreNearestRank() {
    #expect(TraceReport.percentile([1, 2, 3, 4, 5, 6, 7, 8, 9, 10], 0.5) == 5)
    #expect(TraceReport.percentile([1, 2, 3, 4, 5, 6, 7, 8, 9, 10], 0.95) == 10)
    #expect(TraceReport.percentile([7], 0.95) == 7)
}

// MARK: - Prompt versions and the eval harness

@Test func promptFilesCarryVersionsThatAreNotSent() {
    #expect(PromptVersions.fast.hasPrefix("fast-"))
    #expect(PromptVersions.assistant.contains("+tools-"))
    #expect(!Prompt.system(.turkish).contains("version:"))
    #expect(!Assistant.system(.turkish).contains("version:"))
}

@Test func theCannedEvalRunReproducesTheKnownScorecard() async throws {
    let text = try String(contentsOf: testDir.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Evals/cases.jsonl"), encoding: .utf8)
    let cases = EvalRunner.load(text)
    #expect(cases.count == 46)
    #expect(cases.filter { $0.route == "assistant" }.count == 9)
    let card = await EvalRunner.run(cases)
    #expect(card.passed == 45)
    #expect(card.cases.first { !$0.pass }?.id == "c22", "the saved Haiku answer adds a thing where a plan question was meant")
    let file = fixtures.appendingPathComponent("eval_scorecard.txt")
    if ProcessInfo.processInfo.environment["OFFLOAD_RECORD"] == "1" { try card.text.write(to: file, atomically: true, encoding: .utf8) }
    let expected = try String(contentsOf: file, encoding: .utf8)
    #expect(card.text == expected, "scorecard changed; rerun with OFFLOAD_RECORD=1 after review")
}
