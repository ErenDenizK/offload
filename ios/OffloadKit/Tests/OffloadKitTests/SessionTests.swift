import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

// The Session with a scripted agent behind it: phases, the one undoable step per turn, the queue.

private let addLaundry: [JSONValue] = [use("add", #"{"title":"Çamaşırları as","area":"home","day":"2026-11-28","span":"çamaşırları asmam lazım"}"#),
                                       use("say", #"{"text":"Çamaşırlar bugüne yazıldı."}"#)]

@Test func happyPathIdleListeningThinkingPlacingIdle() async throws {
    var s = Session()
    let t0 = date("2026-11-28", "12:40")
    #expect(s.handle(.startListening(voice: true), at: t0) == [.startSpeech])
    _ = s.handle(.words("çamaş"), at: t0)
    #expect(s.phase == .listening(words: "çamaş"))
    let effects = s.handle(.finish("çamaşırları asmam lazım"), at: t0)
    #expect(effects.first == .stopSpeech && effects.contains(.persist))
    #expect(s.phase == .thinking(words: "çamaşırları asmam lazım"))
    #expect(s.queue.waiting.map(\.text) == ["çamaşırları asmam lazım"], "held before the call")
    guard case .assist(let call)? = effects.last else { Issue.record("no turn started"); return }
    #expect(call.now == saturday && call.words == "çamaşırları asmam lazım" && call.utterance == "held-1" && call.undo.isEmpty)

    let result = await Agent(transport: FakeTransport([addLaundry])).turn(call, key: "k")
    let after = s.handle(.assisted(token: call.token, result), at: t0.addingTimeInterval(2))
    #expect(after.contains(.persist) && after.contains(.settle(token: call.token, after: Session.placingSeconds)))
    #expect(s.phase == .placing(.init(token: call.token, added: ["n1"], changed: [], caught: ["çamaşırları asmam lazım"])))
    #expect(s.line == .said("Çamaşırlar bugüne yazıldı."))
    #expect(s.state.things.map(\.title) == ["Çamaşırları as"] && s.state.things[0].source == "çamaşırları asmam lazım")
    #expect(s.state.appliedUtterances == ["held-1"] && s.queue.isEmpty && s.canUndo)
    #expect(s.usage.calls == 1 && s.usage.totalCostUSD > 0)
    #expect(s.lastChanges == Session.Changes(utterance: "held-1", rows: [EffectRow(id: "n1", title: "Çamaşırları as", change: .added)]))
    #expect(s.state == result.conversation.workingState, "the Session holds exactly what the tools worked on")

    _ = s.handle(.settled(token: call.token + 99), at: t0)
    #expect(s.phase != .idle, "a stale settle is ignored")
    _ = s.handle(.settled(token: call.token), at: t0)
    #expect(s.phase == .idle)
    // A result that comes twice (or late) is ignored.
    #expect(s.handle(.assisted(token: call.token, result), at: t0).isEmpty && s.state.things.count == 1)
}

@Test func geriAlUndoesEverythingTheTurnDidAsOneStep() async throws {
    var rig = Rig(try fakeDay(), script: [[
        use("move", #"{"id":"n2","day":"2026-11-29","when_said":"yarına"}"#),
        use("add", #"{"title":"Bilgisayarı temizle","area":"home","day":"2026-11-28"}"#),
        use("add", #"{"title":"Selin'le kahve","area":"social","day":"2026-11-28","part":"evening"}"#),
        use("close", #"{"id":"n3"}"#),
        use("say", #"{"text":"Duş yarına geçti; temizlik ve akşam kahvesi bugünde, çamaşır kapandı."}"#),
    ]])
    let before = rig.session.state
    await rig.say("duşu yarına al, bugüne bilgisayar temizliği ekle, akşam Selin'le kahveye çıkacağım, çamaşırı da astım", settle: false)
    guard case .placing(let p) = rig.session.phase else { Issue.record("not placing"); return }
    #expect(p.added == ["n7", "n8"] && p.changed == ["n2", "n3"])
    #expect(rig.session.lastChanges?.rows.count == 4 && rig.session.lastChanges?.changedNothing == false)
    #expect(rig.session.lastChanges?.rows.first { $0.id == "n2" }?.change == .when(from: .day(day("2026-11-28"), part: nil), to: .day(day("2026-11-29"), part: nil)))
    #expect(rig.session.state.things.count == 8 && rig.session.state["n3"]?.state == .done)

    #expect(rig.session.handle(.undo, at: rig.clock) == [.persist])
    #expect(rig.session.state == before, "one undo takes back all four actions, and the turn's id")
    #expect(rig.session.line == .undone && rig.session.phase == .idle && !rig.session.canUndo && rig.session.lastChanges == nil)
    #expect(rig.session.handle(.undo, at: rig.clock).isEmpty)
    // The agent hears about the tap with his next words.
    rig.transport.add([[text("Tamam, hepsi eski yerinde.")]])
    await rig.say("vazgeçtim")
    #expect(rig.transport.sent(1).contains("he tapped undo"))
    #expect(rig.session.lastChanges?.changedNothing == true, "a turn that changed nothing says so")
}

@Test func aSpokenUndoGoesThroughTheAgentAndUndoesTheLastTurn() async throws {
    var rig = Rig(try fakeDay(), script: [
        [use("drop", #"{"id":"n2"}"#), use("say", #"{"text":"Duşu bıraktım."}"#)],
        [use("undo"), use("not_today", #"{"id":"n2"}"#), use("say", #"{"text":"Geri aldım; duş yarına geçti."}"#)],
    ])
    await rig.say("duşu sil")
    #expect(rig.session.state["n2"]?.state == .dropped)
    await rig.say("yok öyle değil, geri al, yarına kalsın")
    #expect(rig.session.state["n2"]?.state == .open && rig.session.state["n2"]?.pickedFor == day("2026-11-29"))
    #expect(rig.session.lastChanges?.undid == true && rig.session.line == .said("Geri aldım; duş yarına geçti."))
    #expect(rig.session.state.appliedUtterances == ["held-2"], "the undone turn's id went with it")
    // Geri al now takes back the second turn only.
    _ = rig.session.handle(.undo, at: rig.clock)
    #expect(rig.session.state["n2"]?.pickedFor == day("2026-11-28") && rig.session.state["n2"]?.state == .open)
}

// "Geri al" is for the moment after a placing.

@Test func aTurnThatAppliedNothingEndsTheMomentForUndo() async throws {
    var rig = Rig(try fakeDay(), script: [[use("drop", #"{"id":"n2"}"#), use("say", #"{"text":"Duşu bıraktım."}"#)],
                                           [text("Bugün fizik dersi ve çamaşır var.")]])
    await rig.say("duşu sil")
    #expect(rig.session.canUndo)
    await rig.say("bugün ne var?")
    #expect(rig.session.line == .said("Bugün fizik dersi ve çamaşır var."))
    #expect(!rig.session.canUndo, "the answer is not a placing: nothing to take back beside it")
    #expect(rig.session.handle(.undo, at: rig.clock).isEmpty && rig.session.state["n2"]?.state == .dropped)
}

@Test func declineAndCancelEndTheMomentForUndo() async throws {
    // "Hayır" on a card.
    var rig = Rig(tightDay(), script: cinema)
    await rig.say("bugün 13'te sinema")
    _ = rig.session.handle(.choose("n1", .notToday("n1")), at: rig.clock)
    #expect(rig.session.canUndo)
    _ = rig.session.handle(.decline, at: rig.clock)
    #expect(!rig.session.canUndo)
    // A talk he cancelled, while listening and while thinking.
    for thinking in [false, true] {
        rig = Rig(try fakeDay())
        _ = rig.session.handle(.choose("n2", .notToday("n2")), at: rig.clock)
        #expect(rig.session.canUndo)
        _ = rig.session.handle(.startListening(voice: true), at: rig.clock)
        if thinking { _ = rig.session.handle(.finish("şey"), at: rig.clock) }
        _ = rig.session.handle(.cancel, at: rig.clock)
        #expect(!rig.session.canUndo && rig.session.phase == .idle)
    }
}

@Test func undoIsOnlyThereForAWhile() throws {
    var s = Session(Snapshot(state: try fakeDay()))
    let t0 = date("2026-11-28", "12:40")
    _ = s.handle(.choose("n2", .drop("n2")), at: t0)
    var soon = s
    #expect(soon.handle(.undo, at: t0.addingTimeInterval(TraceLog.undoWindow)) == [.persist] && soon.state["n2"]?.state == .open)
    // Hours later the same tap takes nothing back.
    #expect(s.canUndo && s.undoExpiresAt == t0.addingTimeInterval(TraceLog.undoWindow))
    #expect(s.handle(.undo, at: t0.addingTimeInterval(TraceLog.undoWindow + 1)).isEmpty)
    #expect(!s.canUndo && s.undoExpiresAt == nil && s.state["n2"]?.state == .dropped)
}

@Test func aSpokenUndoNeverTakesBackATapMadeWhileTheAgentWorked() async throws {
    var rig = Rig(try fakeDay(), script: [[use("drop", #"{"id":"n2"}"#), use("say", #"{"text":"Duşu bıraktım."}"#)],
                                           [use("undo"), use("add", #"{"title":"Süt al"}"#), use("say", #"{"text":"Geri aldım, süt de listede."}"#)]])
    await rig.say("duşu sil")
    _ = rig.session.handle(.startListening(voice: false), at: rig.clock)
    guard let call = assistCall(rig.session.handle(.finish("geri al, süt de al"), at: rig.clock)) else { Issue.record("no turn"); return }
    #expect(!call.undo.isEmpty)
    // While the agent works he closes the laundry by touch: "the last change" is now his tap.
    _ = rig.session.handle(.choose("n3", .close("n3")), at: rig.clock)
    _ = rig.session.handle(.assisted(token: call.token, await rig.agent.turn(call, key: "k")), at: rig.clock)
    #expect(rig.session.state["n3"]?.state == .done, "his tap stands")
    #expect(rig.session.state["n2"]?.state == .dropped && rig.thing("Süt al") == nil, "what was built on the undo is not applied either")
    #expect(rig.session.line != .said("Geri aldım, süt de listede.") && rig.session.lastChanges?.undid == false)
    #expect(rig.session.canUndo, "the tap can still be taken back")
    _ = rig.session.handle(.undo, at: rig.clock)
    #expect(rig.session.state["n3"]?.state == .open)
}

@Test func aTurnIsNeverAppliedTwice() async throws {
    // The app closed after applying held-1 but before the queue was saved: the words are still held.
    var first = Rig(script: [addLaundry])
    _ = first.session.handle(.startListening(voice: false), at: first.clock)
    let held = first.session.handle(.finish("çamaşır"), at: first.clock)
    let queueWithWords = first.session.queue
    guard case .assist(let call)? = held.last else { Issue.record(); return }
    let result = await first.agent.turn(call, key: "k")
    _ = first.session.handle(.assisted(token: call.token, result), at: first.clock)
    var restarted = Rig(script: [addLaundry])
    restarted.session = Session(Snapshot(state: first.session.state, queue: queueWithWords))
    let effects = await restarted.send(.appeared)
    #expect(restarted.session.state.things.count == 1 && restarted.session.queue.isEmpty)
    #expect(!effects.contains { if case .assist = $0 { return true } else { return false } }, "no second turn for words already applied")
    #expect(restarted.transport.seen.isEmpty)
    // And the reducer itself refuses a second application under the same id.
    #expect(Reducer.reduce(first.session.state, result.applied, now: saturday, utterance: "held-1").replayed)
}

@Test func offlineWordsAreHeldAndPlacedInOrderWhenTheNetworkIsBack() async throws {
    var rig = Rig()
    rig.transport.add([.failure(.offline)])
    await rig.say("süt al")
    #expect(rig.session.phase == .held(words: "süt al", reason: .offline) && rig.session.line == .failure(.offline))
    #expect(rig.session.state.things.isEmpty && rig.session.conversation?.messages.isEmpty != false, "a failed turn leaves no trace in the conversation")
    rig.transport.add([.failure(.offline)])
    await rig.say("yarın ekmek al")
    #expect(rig.session.queue.waiting.map(\.text) == ["süt al", "yarın ekmek al"])
    // Saved and loaded while offline: nothing he said is lost.
    let back = try JSONDecoder.offload.decode(Snapshot.self, from: try JSONEncoder.offload.encode(rig.session.snapshot))
    rig.session = Session(back)
    rig.clock = date("2026-11-29", "09:00")
    rig.transport.add([[use("add", #"{"title":"Süt al"}"#), use("say", #"{"text":"Süt listede."}"#)],
                       [use("add", #"{"title":"Ekmek al","day":"2026-11-29","when_said":"yarın"}"#), use("say", #"{"text":"Ekmek yarına yazıldı."}"#)]])
    await rig.send(.retryHeld)
    #expect(rig.titles() == ["Süt al", "Ekmek al"] && rig.session.queue.isEmpty)
    #expect(rig.thing("Ekmek al")?.pickedFor == day("2026-11-29"), "tomorrow is counted from when he said it")
    #expect(rig.transport.sent(3).contains("now: Cumartesi 28 Kasım 2026"))
    #expect(rig.session.phase == .idle && rig.session.line == .said("Ekmek yarına yazıldı."))
}

@Test func newWordsBehindAnOlderHeldItemAreHeldNotLeftThinking() async throws {
    var rig = Rig()
    rig.transport.add([.failure(.offline), .failure(.offline)])
    await rig.say("süt al")
    #expect(rig.session.phase == .held(words: "süt al", reason: .offline))
    // Still offline: the oldest item runs first and fails again; nothing else is in flight.
    await rig.say("yarın ekmek al")
    #expect(rig.session.assistInFlight == nil && rig.transport.seen.count == 2)
    #expect(rig.session.phase == .held(words: "yarın ekmek al", reason: .offline), "not thinking with no call in flight")
    #expect(rig.session.queue.waiting.map(\.text) == ["süt al", "yarın ekmek al"])
    // He can speak again from there.
    #expect(rig.session.handle(.startListening(voice: true), at: rig.clock) == [.startSpeech])
}

private func retryDelay(_ effects: [Session.Effect]) -> TimeInterval? {
    for case .retryHeld(let after) in effects { return after }
    return nil
}

@Test func aFailureWorthRetryingGetsOneAutomaticRetryNeverALoop() async throws {
    let milk: [JSONValue] = [use("add", #"{"title":"Süt al"}"#), use("say", #"{"text":"Süt listede."}"#)]
    var rig = Rig()
    rig.transport.add([.failure(.timeout), .failure(.timeout), .failure(.timeout)])
    #expect(retryDelay(await rig.say("süt al")) == Session.retryBackOff, "the app sends .retryHeld after the back-off")
    // The automatic retry fails too: nothing more is asked for, the words wait for the next foreground.
    let again = await rig.send(.retryHeld)
    #expect(rig.transport.seen.count == 2 && retryDelay(again) == nil)
    #expect(rig.session.phase == .held(words: "süt al", reason: .timeout) && rig.session.queue.waiting.count == 1)
    // Coming back to the app tries again, and that try may ask for one retry of its own.
    #expect(retryDelay(await rig.send(.appeared)) == Session.retryBackOff)
    rig.transport.add([milk])
    #expect(retryDelay(await rig.send(.retryHeld)) == nil)
    #expect(rig.titles() == ["Süt al"] && rig.session.queue.isEmpty)
}

@Test func onlyFailuresThatMayPassSoonAreRetriedAutomatically() async throws {
    let cases: [(FakeTransport.Reply, TimeInterval?)] = [
        (.failure(.timeout), Session.retryBackOff),
        (.response(errorResponse(500, type: "api_error")), Session.retryBackOff),
        (.response(errorResponse(529, type: "overloaded_error")), Session.retryBackOff),
        (.response(errorResponse(429, type: "rate_limit_error")), Session.retryBackOff),
        (.response(errorResponse(429, type: "rate_limit_error", headers: ["retry-after": "20"])), 20),
        (.response(errorResponse(429, type: "rate_limit_error", headers: ["retry-after": "1"])), Session.retryBackOff),
        (.response(errorResponse(429, type: "rate_limit_error", headers: ["retry-after": "600"])), nil),
        (.failure(.offline), nil),
        (.response(errorResponse(401, type: "authentication_error")), nil),
        (.response(errorResponse(402, type: "billing_error")), nil),
    ]
    for (reply, expected) in cases {
        var rig = Rig()
        rig.transport.add([reply])
        #expect(retryDelay(await rig.say("süt al")) == expected, "\(reply)")
        guard case .held = rig.session.phase else { Issue.record("not held: \(rig.session.phase)"); continue }
    }
    var rig = Rig()
    rig.key = nil
    #expect(retryDelay(await rig.say("süt al")) == nil)
}

/// What the app can show: the held words (`queue.waiting`) and the words set aside (`queue.setAside`).
@Test func whatIsHeldAndWhatIsSetAsideCanBeRead() async throws {
    var rig = Rig()
    rig.transport.add([.response(answer([text("x")], stop: "refusal")), .failure(.offline), .failure(.offline)])
    await rig.say("şunu yap")
    await rig.say("süt al")
    await rig.say("yarın ekmek al")
    #expect(rig.session.queue.waiting.map(\.text) == ["süt al", "yarın ekmek al"])
    #expect(rig.session.queue.setAside.map(\.text) == ["şunu yap"])
}

@Test func aFailureAfterActionsAppliesNothingAndTheRetryStartsClean() async throws {
    var rig = Rig()
    rig.agent.config.quietEnd = false
    rig.transport.add([.response(answer([use("add", #"{"title":"Süt al"}"#)])), .failure(.timeout)])
    await rig.say("süt al")
    #expect(rig.session.state.things.isEmpty && rig.session.phase == .held(words: "süt al", reason: .timeout))
    rig.transport.add([[use("add", #"{"title":"Süt al"}"#), use("say", #"{"text":"Süt listede."}"#)]])
    await rig.send(.retryHeld)
    #expect(rig.titles() == ["Süt al"], "once, not twice")
    #expect(!rig.transport.sent(2).contains("tool_result"), "the retry does not carry the failed attempt")
}

@Test func wordsThatCannotBeHandledStayOnTheStage() async throws {
    var rig = Rig()
    rig.transport.add([.response(answer([text("x")], stop: "refusal"))])
    await rig.say("şunu yap")
    #expect(rig.session.phase == .notPlaced(words: "şunu yap", reason: .refusal))
    #expect(rig.session.queue.isEmpty && rig.session.queue.setAside.map(\.text) == ["şunu yap"])
    _ = rig.session.handle(.dismiss, at: rig.clock)
    #expect(rig.session.phase == .idle)
    // No key: held, and placed once a key is there.
    rig.key = nil
    await rig.say("süt al")
    #expect(rig.session.phase == .held(words: "süt al", reason: .noKey))
    rig.key = "k"
    rig.transport.add([[use("add", #"{"title":"Süt al"}"#), use("say", #"{"text":"Süt listede."}"#)]])
    await rig.send(.retryHeld)
    #expect(rig.titles() == ["Süt al"])
}

@Test func aVentChangesNothingAndIsAnswered() async throws {
    var rig = Rig(try fakeDay(), script: [[use("say", #"{"text":"Uzun bir gün olmuş. Bugünden geriye duş ve çamaşır kaldı; istersen yarına alırım."}"#)]])
    let before = rig.session.state.things
    await rig.say("of çok yoruldum bugün")
    #expect(rig.session.state.things == before && !rig.session.canUndo)
    guard case .assistant(let turn) = rig.session.phase else { Issue.record("expected the agent's answer"); return }
    #expect(turn.answers.isEmpty && turn.text?.hasPrefix("Uzun bir gün") == true && turn.words == "of çok yoruldum bugün")
    #expect(rig.session.lastChanges?.changedNothing == true)
    #expect(rig.session.log.map(\.fromUser) == [true, false])
}

@Test func aQuestionAndItsAnswerTappedOrSpokenStayInOneConversation() async throws {
    var rig = Rig(try fakeDay(), script: [
        [use("not_today", #"{"id":"n4"}"#)],
        [use("ask", #"{"question":"Teslim günü geçtiği için bugünde görünüyor. Ne yapalım?","answers":["Yeni tarih","Tarihsiz kalsın","Bırak"]}"#)],
        [use("edit", #"{"id":"n4","deadline":null}"#), use("say", #"{"text":"Kira dekontu tarihsiz bekliyor."}"#)],
    ])
    await rig.say("kira dekontunu bugünden kaldır")
    #expect(rig.session.phase == .assistant(.init(words: "kira dekontunu bugünden kaldır", text: "Teslim günü geçtiği için bugünde görünüyor. Ne yapalım?",
                                                  answers: ["Yeni tarih", "Tarihsiz kalsın", "Bırak"])))
    await rig.send(.answer("Tarihsiz kalsın"))
    #expect(rig.thing("Kira dekontu")?.deadline == nil)
    #expect(rig.transport.sent(2).contains("Ne yapalım?") && rig.transport.sent(2).contains("<words>\\nTarihsiz kalsın\\n</words>"))
    #expect(!DayView.things(rig.session.state, on: saturday.day, today: saturday.day).contains { $0.title == "Kira dekontu" }, "off today")
    #expect(Views.waiting(rig.session.state).contains { $0.title == "Kira dekontu" })
}

/// A work that fills today; a long fixed entry pushes its hours to other days: a change he did not name.
private func tightDay() -> OffloadState {
    Reducer.reduce(OffloadState(), [Op(.add(NewThing(title: "Rapor", deadline: Deadline(day: day("2026-11-29")), hours: 4)))], now: saturday).state
}

@Test func aHeldTurnRetriedWhileItsStageIsOpenLeavesTheHeldStage() async throws {
    let milk: [JSONValue] = [use("add", #"{"title":"Süt al"}"#), use("say", #"{"text":"Süt listede."}"#)]
    // Placed by the retry: the stage places, it does not keep saying "held".
    var rig = Rig()
    rig.transport.add([.failure(.timeout)])
    await rig.say("süt al")
    #expect(rig.session.phase == .held(words: "süt al", reason: .timeout))
    rig.transport.add([milk])
    let effects = await rig.send(.retryHeld, settle: false)
    guard case .placing(let p) = rig.session.phase else { Issue.record("still \(rig.session.phase)"); return }
    #expect(p.added == ["n1"] && effects.contains(.settle(token: p.token, after: Session.placingSeconds)))

    // A question from the retry reaches him.
    rig = Rig(try fakeDay())
    rig.transport.add([.failure(.timeout)])
    await rig.say("kira dekontunu bugünden kaldır")
    rig.transport.add([[use("ask", #"{"question":"Ne yapalım?","answers":["Yeni tarih","Bırak"]}"#)]])
    await rig.send(.retryHeld)
    #expect(rig.session.phase == .assistant(.init(words: "kira dekontunu bugünden kaldır", text: "Ne yapalım?", answers: ["Yeni tarih", "Bırak"])))

    // And so does a proposal.
    rig = Rig(tightDay())
    rig.transport.add([.failure(.timeout)])
    await rig.say("bugün 13'te sinema")
    rig.transport.add(cinema)
    await rig.send(.retryHeld)
    guard case .proposal(let card) = rig.session.phase else { Issue.record("no card: \(rig.session.phase)"); return }
    #expect(card.draft != nil && rig.session.trace.records.last?.proposal == "shown")

    // A second hold while the stage is open keeps the stage, with the newer reason.
    rig = Rig()
    rig.transport.add([.failure(.timeout), .failure(.offline)])
    await rig.say("süt al")
    await rig.send(.retryHeld)
    #expect(rig.session.phase == .held(words: "süt al", reason: .offline))
}

@Test func aHeldTurnRetriedAfterHeLeftTheStageIsPlacedQuietly() async throws {
    let milk: [JSONValue] = [use("add", #"{"title":"Süt al"}"#), use("say", #"{"text":"Süt listede."}"#)]
    // Dismissed: the retry places off-stage, with no placing phase.
    var rig = Rig()
    rig.transport.add([.failure(.timeout)])
    await rig.say("süt al")
    _ = rig.session.handle(.dismiss, at: rig.clock)
    rig.transport.add([milk])
    let effects = await rig.send(.retryHeld, settle: false)
    #expect(rig.session.phase == .idle && rig.titles() == ["Süt al"] && rig.session.line == .said("Süt listede."))
    #expect(!effects.contains { if case .settle = $0 { return true } else { return false } })

    // Speaking again from the held stage: the retry of the older words does not take the stage from him.
    rig = Rig()
    rig.transport.add([.failure(.timeout)])
    await rig.say("süt al")
    _ = rig.session.handle(.startListening(voice: true), at: rig.clock)
    _ = rig.session.handle(.words("yarın"), at: rig.clock)
    rig.transport.add([milk])
    await rig.send(.retryHeld, settle: false)
    #expect(rig.session.phase == .listening(words: "yarın") && rig.titles() == ["Süt al"])
}

private let cinema: [[JSONValue]] = [
    [use("add", #"{"title":"Sinema","kind":"fixed","day":"2026-11-28","time":"13:00","minutes":570}"#), use("say", #"{"text":"Sinema 13:00'e yazıldı."}"#)],
    [use("propose", #"{"draft_id":"held-1-d1","line":"Sinema bugünü dolduruyor; rapor yarına kayıyor. Öyle yapayım mı?"}"#)],
]

@Test func needsConsentThenProposeThenYesApplies() async throws {
    var rig = Rig(tightDay(), script: cinema)
    await rig.say("bugün 13'te sinema")
    guard case .proposal(let p) = rig.session.phase else { Issue.record("expected a card"); return }
    #expect(p.source == .assistant(line: "Sinema bugünü dolduruyor; rapor yarına kayıyor. Öyle yapayım mı?"))
    #expect(rig.session.state.things.map(\.title) == ["Rapor"] && !rig.session.canUndo, "nothing changed before his yes")
    #expect(p.draft?.stateHash == Simulator.hash(rig.session.state), "the draft was made on exactly the state the Session holds")

    await rig.send(.accept, settle: false)
    guard case .placing(let placing) = rig.session.phase else { Issue.record("not placing"); return }
    #expect(placing.added == ["n2"] && rig.titles() == ["Rapor", "Sinema"])
    #expect(rig.session.lastChanges?.utterance == "held-1-d1" && rig.session.lastChanges?.rows.count == 2)
    #expect(rig.session.trace.records.last?.proposal == "accepted")
    // One undo takes the whole draft back; accepting twice changes nothing.
    let applied = rig.session.state
    #expect(Simulator.apply(p.draft!, to: applied, now: saturday).replayed)
    _ = rig.session.handle(.undo, at: rig.clock)
    #expect(rig.titles() == ["Rapor"] && rig.session.state.things == tightDay().things)
}

@Test func noOnADraftChangesNothingAndTheAgentIsTold() async throws {
    var rig = Rig(tightDay(), script: cinema)
    await rig.say("bugün 13'te sinema")
    #expect(rig.session.handle(.decline, at: rig.clock) == [.persist])
    #expect(rig.session.phase == .idle && rig.titles() == ["Rapor"] && rig.session.trace.records.last?.proposal == "declined")
    rig.transport.add([[text("Tamam, sinemayı yazmadım.")]])
    await rig.say("boşver")
    #expect(rig.transport.sent(2).contains("he tapped no on the draft"))
    #expect(rig.transport.sent(2).contains("shown to him; nothing changes until he says yes"))
}

@Test func aSpokenYesToADraftAppliesItThroughTheAgent() async throws {
    var rig = Rig(tightDay(), script: cinema + [[use("apply", #"{"draft_id":"held-1-d1"}"#), use("say", #"{"text":"Sinema yazıldı, rapor yarında."}"#)]])
    await rig.say("bugün 13'te sinema")
    await rig.say("evet öyle yap")
    #expect(rig.titles() == ["Rapor", "Sinema"] && rig.session.canUndo)
    #expect(rig.session.state.appliedUtterances == ["held-1", "held-2"])
}

@Test func theLastResortWhenTheAgentHasNothingToShow() async throws {
    var rig = Rig()
    rig.agent.config.maxRounds = 1
    rig.transport.add([[use("view", #"{"from":"2026-12-01","to":"2026-12-02"}"#)], [text("Harika!")]])
    await rig.say("şey")
    #expect(rig.session.phase == .unclear(words: "şey", question: nil, choices: []) && rig.session.line == .unclear(question: nil))
    // The words can be sent again from there.
    rig.transport.add([[text("Buradayım, söyle.")]])
    await rig.send(.finish("şey, bir şey diyecektim"))
    #expect(rig.session.line == .said("Buradayım, söyle."))
}

@Test func aTapInAPopIsUndoableAndToldToTheAgentThroughTheView() async throws {
    var rig = Rig(try fakeDay(), script: [[text("Duş yarında duruyor.")], [text("Evet, yarında.")]])
    await rig.say("duş nerede")
    #expect(rig.session.handle(.choose("n2", .notToday("n2")), at: rig.clock) == [.persist])
    #expect(rig.session.lastChanges?.utterance == "tap" && rig.session.canUndo)
    await rig.say("şimdi?")
    #expect(rig.transport.sent(1).components(separatedBy: "TODAY 2026-11-28").count == 3, "his things changed: the view is sent again")
}

@Test func aConversationEndsAfterSilenceOrAtMidnight() async throws {
    var rig = Rig(script: [[text("Buradayım.")], [text("Buradayım.")], [text("Günaydın.")]])
    await rig.say("selam")
    let first = rig.session.conversation?.id
    rig.clock = rig.clock.addingTimeInterval(60)
    await rig.say("orada mısın")
    #expect(rig.session.conversation?.id == first && rig.session.conversation?.turns == 2)
    rig.clock = rig.clock.addingTimeInterval(Conversation.idleSeconds + 60)
    await rig.say("günaydın")
    #expect(rig.session.conversation?.id != first && rig.session.conversation?.turns == 1)
    #expect(rig.transport.sent(2).contains("dates:"), "a new conversation gets the date table again")
    // Memory is not stored: after a restart a new conversation starts, and nothing is replayed.
    let restarted = Session(rig.session.snapshot)
    #expect(restarted.conversation == nil && restarted.queue.isEmpty)
}

@Test func emptyWordsAndCancel() async throws {
    var rig = Rig(script: [addLaundry])
    await rig.say("   ")
    #expect(rig.session.phase == .idle && rig.session.line == .nothingHeard && rig.session.queue.isEmpty)
    _ = rig.session.handle(.startListening(voice: true), at: rig.clock)
    #expect(rig.session.handle(.cancel, at: rig.clock) == [.stopSpeech] && rig.session.phase == .idle)
    // Cancelled while thinking: the words are held and still placed, quietly.
    _ = rig.session.handle(.startListening(voice: false), at: rig.clock)
    let effects = rig.session.handle(.finish("çamaşır"), at: rig.clock)
    _ = rig.session.handle(.cancel, at: rig.clock)
    guard case .assist(let call)? = effects.last else { Issue.record(); return }
    let after = rig.session.handle(.assisted(token: call.token, await rig.agent.turn(call, key: "k")), at: rig.clock)
    #expect(rig.session.phase == .idle && rig.titles() == ["Çamaşırları as"] && !after.contains { if case .settle = $0 { return true } else { return false } })
    _ = rig.session.handle(.eraseAll, at: rig.clock)
    #expect(rig.session.state.things.isEmpty && rig.session.usage.calls == 0)
}

private func assistCall(_ effects: [Session.Effect]) -> Session.AssistCall? {
    for case .assist(let call) in effects { return call }
    return nil
}

@Test func anAnswerFromBeforeAnEraseNeverApplies() async throws {
    var rig = Rig(try fakeDay(), script: [[use("drop", #"{"id":"n2"}"#), use("say", #"{"text":"Duşu bıraktım."}"#)],
                                           [use("add", #"{"title":"Süt al"}"#), use("say", #"{"text":"Süt listede."}"#)]])
    _ = rig.session.handle(.startListening(voice: false), at: rig.clock)
    guard let old = assistCall(rig.session.handle(.finish("duşu sil"), at: rig.clock)) else { Issue.record("no turn"); return }
    let oldResult = await rig.agent.turn(old, key: "k")
    // He erases everything while that turn is in flight, then speaks again before it returns.
    #expect(rig.session.handle(.eraseAll, at: rig.clock) == [.erase])
    _ = rig.session.handle(.startListening(voice: false), at: rig.clock)
    guard let new = assistCall(rig.session.handle(.finish("süt al"), at: rig.clock)) else { Issue.record("no new turn"); return }
    #expect(new.token != old.token && new.heldID != old.heldID)

    #expect(rig.session.handle(.assisted(token: old.token, oldResult), at: rig.clock).isEmpty, "the old answer matches nothing")
    #expect(rig.session.state.things.isEmpty && rig.session.queue.waiting.map(\.text) == ["süt al"])
    #expect(rig.session.phase == .thinking(words: "süt al"))
    _ = rig.session.handle(.assisted(token: new.token, await rig.agent.turn(new, key: "k")), at: rig.clock)
    #expect(rig.titles() == ["Süt al"] && rig.session.queue.isEmpty)
}

/// The app also replaces its Session by a fresh one (after erase, for a sample day): an answer meant
/// for the Session before must not match a turn of the new one.
@Test func anAnswerMeantForAnotherSessionNeverApplies() async throws {
    var before = Rig(try fakeDay(), script: [[use("drop", #"{"id":"n2"}"#), use("say", #"{"text":"Duşu bıraktım."}"#)]])
    _ = before.session.handle(.startListening(voice: false), at: before.clock)
    guard let old = assistCall(before.session.handle(.finish("duşu sil"), at: before.clock)) else { Issue.record("no turn"); return }
    let oldResult = await before.agent.turn(old, key: "k")
    var fresh = Session(Snapshot(state: try fakeDay()))
    _ = fresh.handle(.startListening(voice: false), at: before.clock)
    guard let new = assistCall(fresh.handle(.finish("süt al"), at: before.clock)) else { Issue.record("no new turn"); return }
    #expect(new.token != old.token)
    #expect(fresh.handle(.assisted(token: old.token, oldResult), at: before.clock).isEmpty)
    #expect(fresh.state["n2"]?.state == .open && fresh.queue.waiting.map(\.text) == ["süt al"])
}

@Test func thingsChangedUnderTheTurnNeverShowAClaimThatDidNotHold() async throws {
    var rig = Rig(try fakeDay())
    _ = rig.session.handle(.startListening(voice: false), at: rig.clock)
    guard case .assist(let call)? = rig.session.handle(.finish("duşu kapat"), at: rig.clock).last else { Issue.record(); return }
    // While the agent works, he drops the thing by touch.
    _ = rig.session.handle(.choose("n2", .drop("n2")), at: rig.clock)
    rig.transport.add([[use("close", #"{"id":"n2"}"#), use("say", #"{"text":"Duş kapandı."}"#)]])
    _ = rig.session.handle(.assisted(token: call.token, await rig.agent.turn(call, key: "k")), at: rig.clock)
    #expect(rig.session.state["n2"]?.state == .dropped)
    #expect(rig.session.line != .said("Duş kapandı."))
    #expect(rig.session.trace.records.last?.rejections.contains("alreadyClosed") == true)
}

// MARK: - Sending early (speed ladder, rung d)

@Test func aPreviewIsTheTurnFinishWouldStartAndChangesNothing() async throws {
    var rig = Rig(script: [[use("add", #"{"title":"Süt al"}"#), use("say", #"{"text":"Süt listede."}"#)]])
    _ = rig.session.handle(.startListening(voice: false), at: rig.clock)
    let early = try #require(rig.session.preview("süt al", at: rig.clock))
    #expect(rig.session.queue.isEmpty && rig.session.state.things.isEmpty, "a preview holds and changes nothing")
    // He went on speaking: the early call does not answer the longer sentence.
    let longer = try #require(rig.session.preview("süt al bir de ekmek", at: rig.clock))
    #expect(!longer.isAnswered(by: early))
    // He stopped: the real turn, a second later, asks the same thing.
    let result = await rig.agent.turn(early, key: rig.key)
    rig.clock = rig.clock.addingTimeInterval(1)
    let effects = rig.session.handle(.finish("süt al"), at: rig.clock)
    let real = try #require(effects.compactMap { e -> Session.AssistCall? in if case .assist(let c) = e { return c } else { return nil } }.first)
    #expect(real.isAnswered(by: early))
    _ = rig.session.handle(.assisted(token: real.token, result), at: rig.clock)
    #expect(rig.titles() == ["Süt al"] && rig.transport.seen.count == 1, "one request, made early")
}
