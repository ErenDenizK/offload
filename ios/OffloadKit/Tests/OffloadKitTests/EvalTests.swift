import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

private func caseFile() throws -> [EvalRunner.Case] {
    EvalRunner.load(try String(contentsOf: testDir.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Evals/cases.jsonl"), encoding: .utf8))
}

@Test func theScriptedEvalRunPassesEveryCase() async throws {
    let cases = try caseFile()
    #expect(cases.count == 87)
    #expect(cases.filter { $0.id.hasPrefix("l") }.count == 28, "the cases modelled on the live failures")
    let card = await EvalRunner.run(cases)
    #expect(card.total == 86 && card.cases.filter(\.skipped).map(\.id) == ["l28"], "a case without a script runs live only")
    for c in card.cases where !c.pass && !c.skipped { Issue.record("\(c.id): \(c.failures)") }
    #expect(card.passed == 86 && card.passRate == 1 && card.mode == "scripted" && card.promptVersion == PromptVersions.agent(reminders: false))
    #expect(card.roundsPerTurn >= 1 && card.tokens.input > 0 && card.costUSD > 0)
    #expect(card.text.contains("passed 86/86 (100%)") && card.text.contains("rounds per turn"))
    // The card is JSON with the numbers a comparison needs.
    guard case .object(let o)? = JSONValue.parse(try JSONEncoder().encode(card)) else { Issue.record(); return }
    for key in ["passRate", "latencyP50Ms", "latencyP95Ms", "tokens", "costUSD", "roundsPerTurn", "model", "cases"] { #expect(o[key] != nil, "\(key)") }
}

@Test func theEndStateIsWhatIsGraded() async throws {
    let line = #"{"id":"x","now":"2026-11-30 10:00","things":[{"id":"t1","title":"Duş","day":"today"}],"steps":[{"say":"duşu yarına al","end":"ask","changes":false}],"script":[[{"type":"tool_use","name":"add","input":{"title":"Duş","day":"2026-12-01","allow_similar":true}},{"type":"tool_use","name":"say","input":{"text":"Duş yarına geçti."}}]],"expect":{"things":[{"match":"duş","count":1,"day":"tomorrow","kind":"fixed","area":"home","deadline":"2026-12-05"},{"match":"kahve"}],"added":0,"unchanged":true,"reference":{"ops":[{"op":"move","id":"t1","day":"2026-12-01"}]}}}"#
    let card = await EvalRunner.run(EvalRunner.load(line))
    let f = try #require(card.cases.first).failures
    #expect(!card.cases[0].pass && card.passed == 0)
    #expect(f.contains("turn 1: expected ask, got reply") && f.contains("turn 1: expected no change, got a change"))
    #expect(f.contains("\"duş\" (open): expected 1, found 2 (Duş, Duş)"), "\(f)")
    #expect(f.contains { $0.hasPrefix("\"duş\": ") && $0.contains("kind thing, expected fixed") && $0.contains("deadline none, expected 2026-12-05") })
    #expect(f.contains { $0.hasPrefix("\"kahve\" (open): not found") } && f.contains("expected 0 more open things, got 1"))
    #expect(f.contains("missing: t1 day 2026-12-01") && f.contains("extra: add thing day 2026-12-01") && f.contains { $0.hasPrefix("expected no change") })
    // A script that runs out is a failure, not a pass.
    let short = line.replacingOccurrences(of: #","allow_similar":true"#, with: "")
    #expect((await EvalRunner.run(EvalRunner.load(short))).cases[0].failures.contains("turn 1: failure:offline"))
}

@Test func aCasePassesOnlyIfEveryRunPasses() async throws {
    let cases = Array(try caseFile().prefix(3))
    let card = await EvalRunner.run(cases, runs: 3)
    #expect(card.runs == 3 && card.cases.allSatisfy { $0.runs == 3 && $0.passes == 3 && $0.pass })
    #expect(card.text.contains("3/3") && card.text.contains("3 runs each"))
    // Flaky: the "API" answers well once, then badly.
    let flaky = FakeTransport([[use("move", #"{"id":"t1","day":"2026-12-01"}"#), use("say", #"{"text":"Duş yarına geçti."}"#)],
                               [use("say", #"{"text":"Tamam."}"#)]])
    let live = await EvalRunner.run([cases[0]], key: "k", live: flaky, runs: 2)
    #expect(live.mode == "live" && live.cases[0].passes == 1 && !live.cases[0].pass && live.passed == 0)
}

@Test func aReplayReportsWhetherTheEndStateMatches() async throws {
    let start = try fakeDay()
    let end = Reducer.reduce(start, [Op(.notToday("n2"))], now: saturday).state
    let bundle = TurnBundle(utterance: "held-4", words: "duşu yarına al", day: "2026-11-28", time: "12:40", model: "claude-sonnet-5-5", effort: "medium",
                            promptVersion: "p", language: "tr", startState: start,
                            messages: [json(#"{"role":"user","content":[{"type":"text","text":"<words>duşu yarına al</words>"}]}"#)],
                            requests: [], toolCalls: [], applied: [], undid: false, end: "reply", finalWords: "Duş yarında.", endState: end, usage: [])
    let same = await EvalRunner.replay(bundle, key: "k", transport: FakeTransport([[use("move", #"{"id":"n2","day":"2026-11-29"}"#), use("say", #"{"text":"Yarında."}"#)]]),
                                       config: AgentConfig(models: .haiku))
    #expect(same.matches && same.model == "claude-haiku-5-5" && same.originalModel == "claude-sonnet-5-5" && same.rounds == 1)
    let other = await EvalRunner.replay(bundle, key: "k", transport: FakeTransport([[use("drop", #"{"id":"n2"}"#), use("say", #"{"text":"Bıraktım."}"#)]]))
    #expect(!other.matches && other.missing == ["n2 day 2026-11-29"] && other.extra == ["n2 dropped"])
}

private func scripted(_ c: EvalRunner.Case, _ script: [[JSONValue]]) -> EvalRunner.Case {
    var c = c
    c.script = script
    return c
}

@Test func n04AcceptsAPlainThingOrAFixedEntryAtSevenInTheEvening() async throws {
    let n04 = try #require(try caseFile().first { $0.id == "n04" })
    func passes(_ calls: [JSONValue]) async -> (Bool, [String]) {
        let card = await EvalRunner.run([scripted(n04, [calls + [use("say", #"{"text":"Gym bu akşam 19:00'da."}"#)]])])
        return (card.cases[0].pass, card.cases[0].failures)
    }
    let plain = await passes([use("add", #"{"title":"Gym","day":"2026-11-28","time":"19:00","when_said":"akşam 7'de"}"#)])
    #expect(plain.0, "\(plain.1)")
    let fixed = await passes([use("add", #"{"title":"Gym","kind":"fixed","day":"2026-11-28","time":"19:00","when_said":"akşam 7'de"}"#)])
    #expect(fixed.0, "\(fixed.1)")
    // Nothing else is loosened: another hour, or a second thing, still fails.
    let late = await passes([use("add", #"{"title":"Gym","kind":"fixed","day":"2026-11-28","time":"20:00","when_said":"akşam 8'de"}"#)])
    #expect(!late.0)
    let twice = await passes([use("add", #"{"title":"Gym","kind":"fixed","day":"2026-11-28","time":"19:00","when_said":"akşam 7'de"}"#),
                              use("add", #"{"title":"Spor","allow_similar":true}"#)])
    #expect(!twice.0)
}

@Test func a04AcceptsAProposalOrOneQuestionWhileNothingChanges() async throws {
    let a04 = try #require(try caseFile().first { $0.id == "a04" })
    let proposal = await EvalRunner.run([a04])
    #expect(proposal.cases[0].pass, "\(proposal.cases[0].failures)")
    let question = await EvalRunner.run([scripted(a04, [
        [use("ask", #"{"question":"Raporun bugünkü payını başka günlere mi yayayım, bugün mü kalsın?","answers":["Yay","Kalsın"]}"#)],
    ])])
    #expect(question.cases[0].pass, "\(question.cases[0].failures)")
    // A plain reply is neither; and anything applied without his yes fails.
    let reply = await EvalRunner.run([scripted(a04, [[use("say", #"{"text":"Rapor duruyor."}"#)]])])
    #expect(!reply.cases[0].pass && reply.cases[0].failures.contains("turn 1: expected proposal|ask, got reply"), "\(reply.cases[0].failures)")
    let applied = await EvalRunner.run([scripted(a04, [
        [use("not_today", #"{"id":"t1"}"#), use("ask", #"{"question":"Raporu da kaydırayım mı?","answers":["Evet","Hayır"]}"#)],
    ])])
    #expect(!applied.cases[0].pass)
}

@Test func onlyTheNamedCasesRun() async throws {
    let all = try caseFile()
    let some = EvalRunner.select(all, only: "n04, a04,nope")
    #expect(some.map(\.id) == ["n04", "a04"], "in the file's order; an unknown id selects nothing")
    #expect(EvalRunner.select(all, only: nil).count == all.count)
    let card = await EvalRunner.run(some, runs: 5)
    #expect(card.text.contains("n04   5/5") && card.text.contains("passed 2/2"), "\(card.text)")
}
