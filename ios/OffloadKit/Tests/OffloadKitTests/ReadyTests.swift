import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

// Ready things (the first run's fixed choices): placed by a button with no request, ending like a spoken turn's adds.

private typealias Ready = Session.ReadyThing
private let callMum = Ready("Akşam 7'de annemi ara", area: .social, on: .day(0, hour: 19, minute: 0))
private let writeFriend = Ready("Yarın öğlen bir arkadaşına yaz", area: .social, on: .day(1, hour: 12, minute: 0))
private let walk = Ready("Bir ara yürüyüşe çık")

private func assists(_ effects: [Session.Effect]) -> Bool {
    effects.contains { if case .assist = $0 { return true } else { return false } }
}

@Test func aReadyThingIsPlacedLikeASpokenAddWithNoRequest() throws {
    var s = Session()
    let t0 = date("2026-11-30", "17:05")
    let effects = s.handle(.placeReady(id: "first", [callMum], say: "Saati var; bugünün çizgisine, 19:00'a koydum."), at: t0)
    guard case .placing(let p) = s.phase else { Issue.record("not placing"); return }
    #expect(effects == [.persist, .settle(token: p.token, after: Session.placingSeconds)])
    #expect(p.added == ["n1"] && p.changed.isEmpty && p.caught.isEmpty)
    let t = try #require(s.state["n1"])
    #expect(t.title == "Akşam 7'de annemi ara" && t.kind == .thing && t.area == .social && t.when == .time(day("2026-11-30"), time("19:00")))
    #expect(t.source == nil, "nothing was heard")
    #expect(s.line == .said("Saati var; bugünün çizgisine, 19:00'a koydum."))
    #expect(s.lastChanges == Session.Changes(utterance: "ready-first", rows: [EffectRow(id: "n1", title: t.title, change: .added)]))
    #expect(s.canUndo && s.undoExpiresAt == t0.addingTimeInterval(TraceLog.undoWindow))
    // No request, nothing heard or said, no spend.
    #expect(s.assistInFlight == nil && s.conversation == nil && s.log.isEmpty && s.queue.isEmpty)
    #expect(s.usage == UsageLog() && s.trace.records.isEmpty)
    _ = s.handle(.settled(token: p.token), at: t0)
    #expect(s.phase == .idle)
}

@Test func tomorrowAtNoonIsCountedFromTheEventsDateAcrossAMonthEnd() throws {
    var s = Session()
    _ = s.handle(.placeReady(id: "a", [writeFriend], say: nil), at: date("2026-11-30", "23:10"))
    #expect(s.state["n1"]?.when == .time(day("2026-12-01"), time("12:00")))
    var y = Session()
    _ = y.handle(.placeReady(id: "a", [callMum, writeFriend], say: nil), at: date("2026-12-31", "09:00"))
    #expect(y.state.things.map(\.when) == [.time(day("2026-12-31"), time("19:00")), .time(day("2027-01-01"), time("12:00"))])
}

@Test func aReadyThingWithNoDayLandsWhereAnUndatedAddLands() async throws {
    var s = Session(Snapshot(state: try fakeDay()))
    _ = s.handle(.placeReady(id: "w", [walk], say: nil), at: date("2026-11-28", "12:40"))
    var rig = Rig(try fakeDay(), script: [[use("add", #"{"title":"Bir ara yürüyüşe çık"}"#)]])
    await rig.say("bir ara yürüyüşe çıkayım")
    var spoken = try #require(rig.thing("Bir ara yürüyüşe çık"))
    spoken.source = nil
    #expect(s.state.things.last == spoken, "the same thing an add with only a title makes, but for the heard words")
    #expect(Views.waiting(s.state).map(\.title) == Views.waiting(rig.session.state).map(\.title))
    #expect(s.line == nil, "no say is no line: the app's own summary line never stands in")
}

@Test func twoReadyThingsAreOneUndoThatRestoresExactlyWhatWasThere() throws {
    var s = Session(Snapshot(state: try fakeDay(), line: .nothingHeard))
    let t0 = date("2026-11-28", "12:40")
    var before = s.snapshot
    _ = s.handle(.placeReady(id: "two", [callMum, walk], say: "İkisi de yerinde."), at: t0)
    guard case .placing(let p) = s.phase else { Issue.record("not placing"); return }
    #expect(p.added == ["n7", "n8"] && s.lastChanges?.rows.map(\.id) == ["n7", "n8"])
    #expect(s.state.appliedUtterances == ["ready-two"])
    #expect(s.handle(.undo, at: t0.addingTimeInterval(3)) == [.persist])
    before.line = .undone
    #expect(s.snapshot == before && s.phase == .idle && !s.canUndo && s.lastChanges == nil)
    #expect(s.handle(.undo, at: t0.addingTimeInterval(4)).isEmpty)
}

@Test func aSecondDeliveryOfTheSameReadyIdDoesNothingAlsoAfterARelaunch() throws {
    var s = Session()
    let t0 = date("2026-11-28", "12:40")
    guard case .settle(let token, _)? = s.handle(.placeReady(id: "x", [walk], say: "Burada."), at: t0).last else { Issue.record(); return }
    let placed = s.snapshot, phase = s.phase
    #expect(s.handle(.placeReady(id: "x", [walk], say: "Burada."), at: t0).isEmpty, "idle only: it is still placing")
    _ = s.handle(.settled(token: token), at: t0)
    #expect(s.handle(.placeReady(id: "x", [walk], say: "Burada."), at: t0).isEmpty && s.handle(.placeReady(id: "x", [callMum], say: nil), at: t0).isEmpty)
    #expect(s.snapshot == placed && phase != .idle && s.phase == .idle && s.line == .said("Burada."))
    var relaunched = Session(try JSONDecoder().decode(Snapshot.self, from: JSONEncoder().encode(placed)))
    #expect(relaunched.handle(.placeReady(id: "x", [walk], say: "Burada."), at: t0.addingTimeInterval(60)).isEmpty && relaunched.snapshot == placed)
    // Another id is another placing.
    #expect(!relaunched.handle(.placeReady(id: "y", [callMum], say: nil), at: t0.addingTimeInterval(60)).isEmpty && relaunched.state.things.count == 2)
}

@Test func readyThingsAreOnlyPlacedWhenIdleAndAllOrNothing() async throws {
    var s = Session()
    let t0 = date("2026-11-28", "12:40")
    _ = s.handle(.startListening(voice: false), at: t0)
    #expect(s.handle(.placeReady(id: "x", [walk], say: nil), at: t0).isEmpty && s.phase == .listening(words: ""))
    let thinking = s.handle(.finish("süt al"), at: t0)
    #expect(s.handle(.placeReady(id: "x", [walk], say: nil), at: t0).isEmpty && s.phase == .thinking(words: "süt al"))
    #expect(s.state.things.isEmpty && !s.canUndo)
    guard case .assist(let call)? = thinking.last else { Issue.record(); return }
    let result = await Agent(transport: FakeTransport([[text("Tamam.")]])).turn(call, key: "k")
    _ = s.handle(.assisted(token: call.token, result), at: t0)
    #expect(s.handle(.placeReady(id: "x", [walk], say: nil), at: t0).isEmpty, "not over the agent's answer either")
    // One thing that cannot be placed (no title, a time that does not exist, a day behind) places none.
    var idle = Session()
    for bad in [Ready(" "), Ready("Geç", on: .day(0, hour: 25, minute: 0)), Ready("Dün", on: .day(-1, hour: 9, minute: 0))] {
        #expect(idle.handle(.placeReady(id: "x", [walk, bad], say: "Olmadı."), at: t0).isEmpty)
    }
    #expect(idle.handle(.placeReady(id: "x", [], say: "Olmadı."), at: t0).isEmpty)
    #expect(idle.snapshot == Session().snapshot && idle.phase == .idle && idle.line == nil)
}

@Test func theNextRealTurnNeverHearsOfAReadyPlacingButSeesTheThing() async throws {
    var rig = Rig(at: date("2026-11-30", "17:05"), script: [[text("Bugün akşam annen var.")]])
    let effects = await rig.send(.placeReady(id: "first", [callMum], say: "Saati var; bugünün çizgisine koydum."))
    #expect(!assists(effects) && rig.transport.seen.isEmpty, "no request, with or without a key")
    rig.clock = rig.clock.addingTimeInterval(30)
    await rig.say("bugün ne var")
    let sent = rig.transport.sent(0)
    #expect(rig.transport.seen.count == 1 && !sent.contains("Saati var") && !sent.contains("ready-first"))
    #expect(sent.contains("Akşam 7'de annemi ara"), "the thing is in the view, as any thing is")
    #expect(rig.session.log.map(\.text) == ["bugün ne var", "Bugün akşam annen var."])
    #expect(rig.session.trace.records.map(\.utterance) == ["held-1"] && rig.session.usage.calls == 1)
}

@Test func aReadyThingWithATimeIsRemindedLikeASpokenOne() throws {
    var s = Session()
    let t0 = date("2026-11-30", "17:05")
    _ = s.handle(.reminders(ReminderSettings()), at: t0)
    _ = s.handle(.placeReady(id: "r", [callMum, walk], say: nil), at: t0)
    let spoken = Reducer.reduce(OffloadState(), try ops(#"{"ops":[{"op":"add","title":"Akşam 7'de annemi ara","area":"social","day":"2026-11-30","time":"19:00"},{"op":"add","title":"Bir ara yürüyüşe çık"}]}"#), now: now("2026-11-30", "17:05"))
    let plan = ReminderPlan.plan(s.state, now: now("2026-11-30", "17:05"))
    #expect(plan.count == 1 && plan == ReminderPlan.plan(spoken.state, now: now("2026-11-30", "17:05")))
    #expect(s.state.things == spoken.state.things, "the same things the add tool's ops make")
}
