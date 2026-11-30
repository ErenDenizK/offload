import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

// MARK: - Canned Messages API answers

private func block(_ s: String) -> JSONValue { json(s) }
private func toolUse(_ id: String, _ name: String, _ input: String) -> JSONValue {
    .object(["type": .string("tool_use"), "id": .string(id), "name": .string(name), "input": json(input)])
}

/// An assistant response: an empty thinking block, then the given blocks.
func turnResponse(_ blocks: [JSONValue], stop: String = "tool_use") -> HTTPResponse {
    let body: JSONValue = .object([
        "id": .string("msg_a"), "type": .string("message"), "role": .string("assistant"), "model": .string("claude-haiku-5-5"),
        "content": .array([.object(["type": .string("thinking"), "thinking": .string(""), "signature": .string("s")])] + blocks),
        "stop_reason": .string(stop),
        "usage": .object(["input_tokens": .number(900), "output_tokens": .number(120),
                          "cache_creation_input_tokens": .number(0), "cache_read_input_tokens": .number(3000)]),
    ])
    return HTTPResponse(status: 200, body: Interpreter.encode(body))
}

private let t0 = date("2026-11-28", "12:40")

/// A Saturday with a 4-hour work due tomorrow, a small thing today and one waiting.
private func base() -> OffloadState {
    let out = Reducer.reduce(OffloadState(), [
        Op(.add(NewThing(title: "Rapor", area: .school, deadline: Deadline(day: day("2026-11-29"), time: time("18:00")), hours: 4))),
        Op(.add(NewThing(title: "Çamaşırları as", area: .home, when: .day(day("2026-11-28"), part: nil)))),
        Op(.add(NewThing(title: "Faturayı öde", area: .official))),
    ], now: saturday)
    return out.state
}

private func effects(_ e: [Session.Effect]) -> (Session.Call?, Session.AssistCall?) {
    var c: Session.Call?, a: Session.AssistCall?
    for x in e {
        if case .interpret(let v) = x { c = v }
        if case .assist(let v) = x { a = v }
    }
    return (c, a)
}

private func speak(_ s: inout Session, _ words: String, at: Date = t0) -> (Session.Call?, Session.AssistCall?) {
    _ = s.handle(.startListening(voice: true), at: at)
    return effects(s.handle(.finish(words), at: at))
}

/// Runs one assistant call through the real loop with canned answers and hands the result back.
@discardableResult
private func runAssist(_ s: inout Session, _ call: Session.AssistCall, _ replies: [HTTPResponse], at: Date = t0) async -> (AssistResult, FakeTransport) {
    let t = FakeTransport(replies.map { .response($0) })
    let r = await Assistant(transport: t).turn(call.conversation, words: call.words, state: call.state, now: call.now, key: "sk-fake")
    _ = s.handle(.assisted(token: call.token, r), at: at)
    return (r, t)
}

private let questionAnswer = #"{"route":"assistant","why":"plan","ops":[{"op":"add","title":"Plan yap"},{"op":"say","text":"Bakıyorum."}]}"#

/// Simulate "not today" on the small thing, then propose it.
private func proposeNotToday(_ id: String = "n2") -> [HTTPResponse] {
    [turnResponse([toolUse("tu1", "simulate", #"{"ops":[{"op":"not_today","id":"\#(id)"}]}"#)]),
     turnResponse([toolUse("tu2", "propose", #"{"draft_id":"a1-d1","line":"Çamaşırı yarına alayım mı?","answers":["Yarına al","Kalsın"]}"#)])]
}

// MARK: - Routing

@Test func aPlainCaptureStaysOnTheFastPath() throws {
    var s = Session(Snapshot(state: base()))
    let (c, a) = speak(&s, "süt almam lazım")
    #expect(a == nil)
    let call = try #require(c)
    let e = s.handle(.interpreted(token: call.token, Interpreter.parse(message(#"{"route":"place","why":"unsure","ops":[{"op":"add","title":"Süt al"},{"op":"say","text":"Sütü ekledim."}]}"#))), at: t0)
    #expect(effects(e).1 == nil)
    #expect(s.state.things.last?.title == "Süt al")
    guard case .placing = s.phase else { Issue.record("\(s.phase)"); return }
}

@Test func aQuestionEscalatesAndTheFastOpsAreDropped() throws {
    var s = Session(Snapshot(state: base()))
    let call = try #require(speak(&s, "bu haftayı planla").0)
    let e = s.handle(.interpreted(token: call.token, Interpreter.parse(message(questionAnswer))), at: t0)
    let assist = try #require(effects(e).1)
    #expect(assist.words == "bu haftayı planla")
    #expect(assist.heldID == call.heldID)
    #expect(s.state == base())  // "Plan yap" was not added
    #expect(s.queue.waiting.count == 1, "the words stay held until the assistant answers")
}

@Test func theWholeFlowProposalYesUndo() async throws {
    let start = base()
    var s = Session(Snapshot(state: start))
    let call = try #require(speak(&s, "bugün yetişmiyor").0)
    let assist = try #require(effects(s.handle(.interpreted(token: call.token, Interpreter.parse(message(questionAnswer))), at: t0)).1)
    let (r, transport) = await runAssist(&s, assist, proposeNotToday())
    guard case .success(.proposal(let draft, let line, _)) = r.outcome else { Issue.record("\(r.outcome)"); return }
    #expect(line == "Çamaşırı yarına alayım mı?")
    guard case .proposal(let p) = s.phase else { Issue.record("\(s.phase)"); return }
    #expect(p.draft == draft)
    #expect(p.draft!.effect.rows.map(\.id) == ["n2"])
    #expect(s.state == start, "nothing changes before yes")
    #expect(s.queue.isEmpty)
    #expect(s.log.map(\.text) == ["bugün yetişmiyor", "Çamaşırı yarına alayım mı?"])
    #expect(await transport.seen.count == 2)

    // Tap Evet: one utterance, undone by one undo to the exact state.
    let e = s.handle(.accept, at: t0)
    #expect(e.contains(.persist))
    #expect(s.state["n2"]!.schedule == .day(day("2026-11-29"), part: nil))
    #expect(s.state.appliedUtterances.contains(draft.id))
    guard case .placing = s.phase else { Issue.record("\(s.phase)"); return }
    _ = s.handle(.undo, at: t0)
    #expect(s.state == start)
}

@Test func yesDuringAnOpenProposalGoesToTheAssistantWithoutTheFastPath() async throws {
    var s = Session(Snapshot(state: base()))
    let call = try #require(speak(&s, "bugün yetişmiyor").0)
    let assist = try #require(effects(s.handle(.interpreted(token: call.token, Interpreter.parse(message(questionAnswer))), at: t0)).1)
    await runAssist(&s, assist, proposeNotToday())
    let (fast, next) = speak(&s, "evet", at: t0.addingTimeInterval(400))  // past the 2 minutes: the open card decides
    #expect(fast == nil)
    let yes = try #require(next)
    // A spoken yes: the model calls apply on the shown draft.
    let (r, _) = await runAssist(&s, yes, [turnResponse([toolUse("tu3", "apply", #"{"draft_id":"a1-d1"}"#)])])
    #expect(s.state["n2"]!.schedule == .day(day("2026-11-29"), part: nil))
    // The pending propose got its result first in his next message (tool_result before text).
    let users = r.conversation.messages.filter { if case .object(let o) = $0 { return o["role"] == .string("user") } else { return false } }
    guard case .object(let last)? = users.last, case .array(let content)? = last["content"], case .object(let first)? = content.first else {
        Issue.record(); return
    }
    #expect(first["type"] == .string("tool_result") && first["tool_use_id"] == .string("tu2"))
}

@Test func continuityByTimeAndAfterAnUndo() throws {
    var s = Session(Snapshot(state: base()))
    let c = try #require(speak(&s, "süt").0)
    _ = s.handle(.interpreted(token: c.token, Interpreter.parse(message(#"{"route":"place","why":"unsure","ops":[{"op":"add","title":"Süt al"}]}"#))), at: t0)
    _ = s.handle(.undo, at: t0)
    // Right after an undo, his next words go to the assistant.
    let (fast, assist) = speak(&s, "yok öyle demedim", at: t0.addingTimeInterval(30))
    #expect(fast == nil && assist != nil)
}

@Test func afterTwoMinutesTheFastPathIsBack() async throws {
    var s = Session(Snapshot(state: base()))
    let call = try #require(speak(&s, "bu hafta nasıl").0)
    let assist = try #require(effects(s.handle(.interpreted(token: call.token, Interpreter.parse(message(questionAnswer))), at: t0)).1)
    await runAssist(&s, assist, [turnResponse([toolUse("tu1", "reply", #"{"text":"Hafta sığıyor; pazar dolu."}"#)])])
    guard case .assistant(let turn) = s.phase else { Issue.record("\(s.phase)"); return }
    #expect(turn.text == "Hafta sığıyor; pazar dolu.")
    _ = s.handle(.dismiss, at: t0)
    #expect(speak(&s, "bir de süt", at: t0.addingTimeInterval(60)).1 != nil)
    var s2 = s
    _ = s2.handle(.cancel, at: t0)
    var s3 = Session(Snapshot(state: base()))
    let c3 = try #require(speak(&s3, "bu hafta nasıl").0)
    let a3 = try #require(effects(s3.handle(.interpreted(token: c3.token, Interpreter.parse(message(questionAnswer))), at: t0)).1)
    await runAssist(&s3, a3, [turnResponse([toolUse("tu1", "reply", #"{"text":"Hafta sığıyor."}"#)])])
    _ = s3.handle(.dismiss, at: t0)
    #expect(speak(&s3, "süt al", at: t0.addingTimeInterval(200)).0 != nil)
}

@Test func anAskTurnIsAnsweredByATap() async throws {
    var s = Session(Snapshot(state: base()))
    let call = try #require(speak(&s, "yapamadım").0)
    let assist = try #require(effects(s.handle(.interpreted(token: call.token, Interpreter.parse(message(questionAnswer))), at: t0)).1)
    await runAssist(&s, assist, [turnResponse([toolUse("tu1", "ask", #"{"question":"Tamam, duruyor. Yarına mı alayım?","answers":["Yarına al","Gün seç","Bırak"]}"#)])])
    guard case .assistant(let turn) = s.phase else { Issue.record("\(s.phase)"); return }
    #expect(turn.answers == ["Yarına al", "Gün seç", "Bırak"])
    let next = try #require(effects(s.handle(.answer("Yarına al"), at: t0)).1)
    #expect(next.words == "Yarına al")
}

// MARK: - The effect gate

/// A work today and tomorrow; a long fixed entry today re-plans it, which he did not name.
@Test func aCaptureThatShiftsAnotherWorkBecomesAProposal() throws {
    let start = base()
    var s = Session(Snapshot(state: start))
    let call = try #require(speak(&s, "bugün öğleden sonra sinema var").0)
    let answer = #"{"route":"place","why":"unsure","ops":[{"op":"add","title":"Sinema","kind":"fixed","day":"2026-11-28","time":"13:00","minutes":570}]}"#
    _ = s.handle(.interpreted(token: call.token, Interpreter.parse(message(answer))), at: t0)
    guard case .proposal(let p) = s.phase else { Issue.record("expected the gate: \(s.phase)"); return }
    #expect(p.source == .gate)
    #expect(p.draft!.effect.unnamed == ["n1"])
    #expect(s.state == start)
    _ = s.handle(.accept, at: t0)
    #expect(s.state.things.last?.title == "Sinema")
    #expect(s.state.appliedUtterances == ["held-1"], "applied under the held id: a replay is a no-op")
    _ = s.handle(.undo, at: t0)
    #expect(s.state == start)
}

@Test func aStateChangeBeforeYesReSimulates() throws {
    let answer = #"{"route":"place","why":"unsure","ops":[{"op":"add","title":"Sinema","kind":"fixed","day":"2026-11-28","time":"13:00","minutes":570}]}"#
    func open() throws -> Session {
        var s = Session(Snapshot(state: base()))
        let call = try #require(speak(&s, "sinema").0)
        _ = s.handle(.interpreted(token: call.token, Interpreter.parse(message(answer))), at: t0)
        return s
    }
    // Same effect: an unrelated change, then yes applies.
    var same = try open()
    _ = same.handle(.choose("n3", .drop("n3")), at: t0)
    _ = same.handle(.accept, at: t0)
    #expect(same.state.things.contains { $0.title == "Sinema" })
    // Different effect: the work it shifted is gone; the card updates and asks again.
    var different = try open()
    guard case .proposal(let before) = different.phase else { Issue.record(); return }
    _ = different.handle(.choose("n1", .drop("n1")), at: t0)
    _ = different.handle(.accept, at: t0)
    guard case .proposal(let after) = different.phase else { Issue.record("\(different.phase)"); return }
    #expect(after.draft != before.draft)
    #expect(!different.state.things.contains { $0.title == "Sinema" })
}

@Test func noMeansNothingChanged() throws {
    let answer = #"{"route":"place","why":"unsure","ops":[{"op":"add","title":"Sinema","kind":"fixed","day":"2026-11-28","time":"13:00","minutes":570}]}"#
    var s = Session(Snapshot(state: base()))
    let call = try #require(speak(&s, "sinema").0)
    _ = s.handle(.interpreted(token: call.token, Interpreter.parse(message(answer))), at: t0)
    _ = s.handle(.decline, at: t0)
    #expect(s.phase == .idle)
    #expect(s.state == base())
}

// MARK: - The tool loop

@Test func aHallucinatedIDIsAnErrorAndTheRetryWorks() async throws {
    var conv = Conversation(id: "a1")
    let t = FakeTransport([
        .response(turnResponse([toolUse("tu1", "simulate", #"{"ops":[{"op":"move","id":"n99","day":"2026-11-30"}]}"#)])),
        .response(turnResponse([toolUse("tu2", "simulate", #"{"ops":[{"op":"move","id":"n2","day":"2026-11-30"}]}"#)])),
        .response(turnResponse([toolUse("tu3", "propose", #"{"draft_id":"a1-d1","line":"Çamaşırı pazartesiye alayım mı?","answers":["Evet","Hayır"]}"#)])),
    ])
    let r = await Assistant(transport: t).turn(conv, words: "çamaşırı pazartesiye at", state: base(), now: saturday, key: "k")
    guard case .success(.proposal(let d, _, _)) = r.outcome else { Issue.record("\(r.outcome)"); return }
    #expect(d.ops.map(\.action) == [.move("n2", .day(day("2026-11-30"), part: nil))])
    let second = JSONValue.parse(await t.seen[1].body!)!
    let text = String(data: Interpreter.encode(second), encoding: .utf8)!
    #expect(text.contains(#""is_error":true"#))
    #expect(text.contains("n99: unknownID; ids in view: n1, n2, n3"))
    conv = r.conversation
    #expect(conv.drafts.keys.sorted() == ["a1-d1"])
}

@Test func validatorErrorsAreFedBackAndNeverMakeACard() async throws {
    let t = FakeTransport([
        .response(turnResponse([toolUse("tu1", "simulate", #"{"ops":[{"op":"move","id":"n1","day":"2026-11-30","time":"09:00"},{"op":"close","id":"n2"}]}"#)])),
        .response(turnResponse([toolUse("tu2", "propose", #"{"draft_id":"a1-d1","line":"Böyle mi?","answers":["Evet","Hayır"]}"#)])),
        .response(turnResponse([toolUse("tu3", "reply", #"{"text":"Raporu güne taşıyamıyorum; teslim tarihini değiştirebilirim."}"#)])),
    ])
    let r = await Assistant(transport: t).turn(Conversation(id: "a1"), words: "raporu pazartesiye at", state: base(), now: saturday, key: "k")
    guard case .success(.reply(let text)) = r.outcome else { Issue.record("\(r.outcome)"); return }
    #expect(text != nil)
    let second = String(data: await t.seen[1].body!, encoding: .utf8)!
    #expect(second.contains("op 0 move n1: isAWork; use not_today or edit deadline"))
    let third = String(data: await t.seen[2].body!, encoding: .utf8)!
    #expect(third.contains("propose a1-d1: no such draft; simulate first"))
}

@Test func applyIsGatedToTheShownDraftAfterHisWords() {
    var conv = Conversation(id: "a1")
    conv.begin(words: "x", state: base(), now: saturday)
    // Not shown yet.
    #expect(conv.receive(turnResponse([toolUse("t1", "apply", #"{"draft_id":"a1-d1"}"#)]), state: base(), now: saturday) == .again)
    _ = conv.receive(turnResponse([toolUse("t2", "simulate", #"{"ops":[{"op":"not_today","id":"n2"}]}"#)]), state: base(), now: saturday)
    let shown = conv.receive(turnResponse([toolUse("t3", "propose", #"{"draft_id":"a1-d1","line":"Yarına alayım mı?","answers":["Evet","Hayır"]}"#)]), state: base(), now: saturday)
    guard case .done(.proposal) = shown else { Issue.record("\(shown)"); return }
    // Shown, but he has not spoken since: refused.
    conv.begin(words: "", state: base(), now: saturday)
    var changed = base()
    changed = Reducer.reduce(changed, [Op(.drop("n3"))], now: saturday).state
    // He spoke, but his things changed: refused.
    #expect(conv.receive(turnResponse([toolUse("t4", "apply", #"{"draft_id":"a1-d1"}"#)]), state: changed, now: saturday) == .again)
    guard case .done(.apply(let d)) = conv.receive(turnResponse([toolUse("t5", "apply", #"{"draft_id":"a1-d1"}"#)]), state: base(), now: saturday) else {
        Issue.record("apply should pass on the shown draft after his words"); return
    }
    #expect(d.id == "a1-d1")
    // undo with nothing applied in this conversation is refused.
    #expect(conv.receive(turnResponse([toolUse("t6", "undo", "{}")]), state: base(), now: saturday) == .again)
}

@Test func theStepLimitKeepsTheWords() async throws {
    var s = Session(Snapshot(state: base()))
    let call = try #require(speak(&s, "bu haftayı planla").0)
    let assist = try #require(effects(s.handle(.interpreted(token: call.token, Interpreter.parse(message(questionAnswer))), at: t0)).1)
    let views = (0..<6).map { turnResponse([toolUse("v\($0)", "view", #"{"from":"2026-12-12","to":"2026-12-13"}"#)]) }
    let (r, t) = await runAssist(&s, assist, views)
    #expect(r.outcome == .failure(.malformed("step limit")))
    #expect(await t.seen.count == Conversation.maxRequests)
    #expect(s.phase == .notPlaced(words: "bu haftayı planla", reason: .malformed("step limit")))
    #expect(s.state == base())
}

@Test func atMostThreeSimulationsPerTurn() {
    var conv = Conversation(id: "a1")
    conv.begin(words: "x", state: base(), now: saturday)
    for k in 0..<4 {
        _ = conv.receive(turnResponse([toolUse("s\(k)", "simulate", #"{"ops":[{"op":"not_today","id":"n2"}]}"#)]), state: base(), now: saturday)
    }
    #expect(conv.drafts.count == 3)
    let text = String(data: Interpreter.encode(conv.messages.last!), encoding: .utf8)!
    #expect(text.contains("simulate: at most 3 per turn"))
}

@Test(arguments: ["Harika, hepsi sığıyor!", "Bir. İki. Üç. Dört. Beş.", "Hadi odaklan, geride kaldın.", "Tamam 🎉"])
func aLoudReplyBecomesTheTemplate(_ text: String) {
    var conv = Conversation(id: "a1")
    conv.begin(words: "x", state: base(), now: saturday)
    let input = Interpreter.encode(.object(["text": .string(text)]))
    let step = conv.receive(turnResponse([toolUse("t1", "reply", String(data: input, encoding: .utf8)!)]), state: base(), now: saturday)
    #expect(step == .done(.reply(nil)))
}

@Test func refusalAndCutOffChangeNothing() async throws {
    for stop in ["refusal", "max_tokens"] {
        var s = Session(Snapshot(state: base()))
        let call = try #require(speak(&s, "planla").0)
        let assist = try #require(effects(s.handle(.interpreted(token: call.token, Interpreter.parse(message(questionAnswer))), at: t0)).1)
        let (r, _) = await runAssist(&s, assist, [turnResponse([toolUse("tu1", "simulate", #"{"ops":[{"op":"not_today","id":"n2"}]}"#)]),
                                                  turnResponse([], stop: stop)])
        #expect(r.outcome == .failure(stop == "refusal" ? .refusal : .truncated))
        #expect(s.state == base())
        guard case .notPlaced = s.phase else { Issue.record("\(s.phase)"); return }
    }
}

@Test func anOfflineAssistantTurnIsHeld() async throws {
    var s = Session(Snapshot(state: base()))
    let call = try #require(speak(&s, "bu hafta nasıl").0)
    let assist = try #require(effects(s.handle(.interpreted(token: call.token, Interpreter.parse(message(questionAnswer))), at: t0)).1)
    let r = await Assistant(transport: FakeTransport([.failure(.offline)])).turn(assist.conversation, words: assist.words,
                                                                                state: assist.state, now: assist.now, key: "k")
    _ = s.handle(.assisted(token: assist.token, r), at: t0)
    #expect(s.phase == .held(words: "bu hafta nasıl", reason: .offline))
    #expect(s.queue.waiting.map(\.text) == ["bu hafta nasıl"])
}

@Test func applyingTheSameDraftTwiceChangesNothing() {
    let d = Simulator.simulate([Op(.notToday("n2"))], on: base(), now: saturday, id: "a1-d1")
    let once = Simulator.apply(d, to: base(), now: saturday)
    let twice = Simulator.apply(d, to: once.state, now: saturday)
    #expect(twice.replayed && twice.state == once.state)
}

// MARK: - Requests

@Test func assistantRequestBytesAndCaching() throws {
    var conv = Conversation(id: "a1")
    conv.begin(words: "bu hafta nasıl", state: try sampleState(), now: saturday)
    let b1 = Assistant.body(conv, config: .init())
    _ = conv.receive(turnResponse([toolUse("t1", "view", #"{"from":"2026-12-12","to":"2026-12-13"}"#)]), state: try sampleState(), now: saturday)
    let b2 = Assistant.body(conv, config: .init())
    guard case .object(let o1) = b1, case .object(let o2) = b2 else { Issue.record(); return }
    // Tools and system are the same bytes on every request (the cached prefix).
    #expect(o1["tools"] == o2["tools"] && o1["system"] == o2["system"])
    #expect(o1["model"] == .string("claude-sonnet-5-5"))
    #expect(o1["cache_control"] == json(#"{"type":"ephemeral"}"#))
    #expect(o1["tool_choice"] == json(#"{"type":"auto","disable_parallel_tool_use":true}"#))
    guard case .array(let sys)? = o1["system"], case .object(let s0) = sys[0] else { Issue.record(); return }
    #expect(s0["cache_control"] == json(#"{"type":"ephemeral"}"#))
    #expect(!Assistant.system(.turkish).isEmpty && Assistant.system(.turkish).count > 2000)

    // Strict tools: every parameter required (the API allows 24 optional across all strict schemas;
    // the operations schema alone would use 23, so simulate is not strict and the decoder checks it).
    guard case .array(let tools)? = o1["tools"] else { Issue.record(); return }
    #expect(tools.count == 8)
    var optional = 0
    for case .object(let t) in tools {
        if t["strict"] == .bool(true), case .object(let schema)? = t["input_schema"], case .object(let props)? = schema["properties"] {
            var required: Set<String> = []
            if case .array(let r)? = schema["required"] { for case .string(let k) in r { required.insert(k) } }
            optional += props.keys.filter { !required.contains($0) }.count
            #expect(schema["additionalProperties"] == .bool(false))
        }
        if t["name"] == .string("simulate") { #expect(t["strict"] == nil) }
    }
    #expect(optional == 0)

    // Snapshot of the first request (rerun with OFFLOAD_RECORD=1 after reviewing a change).
    let e = JSONEncoder()
    e.outputFormatting = [.sortedKeys, .prettyPrinted, .withoutEscapingSlashes]
    let actual = String(data: try e.encode(b1), encoding: .utf8)! + "\n"
    let file = fixtures.appendingPathComponent("assistant_request_snapshot.json")
    if ProcessInfo.processInfo.environment["OFFLOAD_RECORD"] == "1" { try actual.write(to: file, atomically: true, encoding: .utf8) }
    let expected = try String(contentsOf: file, encoding: .utf8)
    #expect(actual == expected, "assistant request changed; rerun with OFFLOAD_RECORD=1 after review")
}

@Test func theViewOnlyShowsIdsItHas() throws {
    let v = AssistantView.render(base(), now: saturday)
    #expect(v.ids == ["n1", "n2", "n3"])
    #expect(v.lines.count == 14 + 3)  // 14 days, then deadlines, works, waiting
    #expect(v.lines[0].contains(#""day":"2026-11-28""#))
}

@Test func fastAnswersWithoutARouteArePlaced() {
    let r = Interpreter.parse(message(#"{"ops":[{"op":"add","title":"Süt al"}]}"#))
    guard case .success(let u) = r.outcome else { Issue.record(); return }
    #expect(u.route == .place && u.ops.count == 1)
    let q = Interpreter.parse(message(#"{"route":"assistant","why":"question","ops":[]}"#))
    guard case .success(let a) = q.outcome else { Issue.record("\(q.outcome)"); return }
    #expect(a.route == .assistant && a.why == "question")
}

// MARK: - Fuzzing the tool loop

private struct Rng {
    var s: UInt64
    mutating func next(_ n: Int) -> Int {
        s = s &* 6364136223846793005 &+ 1442695040888963407
        return Int((s >> 33) % UInt64(max(1, n)))
    }
    mutating func pick<T>(_ a: [T]) -> T { a[next(a.count)] }
}

@Test func malformedToolCallsNeverCrashOrChangeAnything() throws {
    var r = Rng(s: 99)
    let names = ["view", "thing", "simulate", "propose", "ask", "reply", "apply", "undo", "", "remember", "VIEW"]
    let values: [JSONValue] = [.null, .bool(true), .number(1e308), .number(-1), .string(""), .string("n1"), .string("2026-11-30"),
                               .string("a1-d1"), .array([]), .array([.string("Evet")]), .array([.string("A"), .string("B")]),
                               json(#"[{"op":"not_today","id":"n2"}]"#), json(#"[{"op":"move","id":"x","day":"9999-12-31"}]"#),
                               json(#"[{"op":"say","text":"!"}]"#), json(#"[{"op":"explode"}]"#), json(#"{"a":[1,{"b":null}]}"#)]
    let keys = ["from", "to", "id", "ops", "draft_id", "line", "answers", "question", "text", "x"]
    let state = base()
    for _ in 0..<1500 {
        var conv = Conversation(id: "a1")
        conv.begin(words: "x", state: state, now: saturday)
        var blocks: [JSONValue] = []
        for k in 0..<(1 + r.next(3)) {
            var input: [String: JSONValue] = [:]
            for _ in 0..<r.next(5) { input[r.pick(keys)] = r.pick(values) }
            let inputValue: JSONValue = r.next(10) == 0 ? r.pick(values) : .object(input)
            blocks.append(.object(["type": .string("tool_use"), "id": .string("t\(k)"), "name": .string(r.pick(names)), "input": inputValue]))
        }
        if r.next(8) == 0 { blocks.append(.object(["type": .string(r.pick(["text", "tool_use", "weird"]))])) }
        let response = r.next(15) == 0 ? HTTPResponse(status: 200, body: Data("{\"content\":".utf8)) : turnResponse(blocks)
        switch conv.receive(response, state: state, now: saturday) {
        case .again, .failed: break
        case .done(let end):
            switch end {
            case .apply, .undo: Issue.record("apply/undo must never pass in a fresh conversation")
            case .proposal(let d, _, _): #expect(d.isClean && conv.drafts[d.id] != nil)
            case .ask(_, let answers): #expect((2...4).contains(answers.count))
            case .reply(let t): #expect(t.map(Voice.isCalm) ?? true)
            }
        }
    }
}
