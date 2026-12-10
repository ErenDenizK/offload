import Foundation
import Testing
@testable import OffloadCore

// Things said in order (`Thing.after`; decision log §57, §93). Fake data: a student's Saturday.

private let today = saturday.day
private let tomorrow = saturday.day.adding(days: 1)

/// Laundry on today; market, bread and a phone call with no day; a class at 15:00.
private func base() -> OffloadState {
    OffloadState(things: [
        Thing(id: "camasir", title: "Çamaşırları as", area: .home, pickedFor: today),
        Thing(id: "market", title: "Markete git", area: .home),
        Thing(id: "ekmek", title: "Ekmek al", area: .home),
        Thing(id: "anne", title: "Annemi ara", area: .social),
        Thing(id: "ders", title: "Fizik dersi", area: .school, kind: .fixed, when: .time(today, time("15:00"))),
    ])
}

private func run(_ s: OffloadState, _ actions: Action...) -> Outcome {
    Reducer.reduce(s, actions.map { Op($0) }, now: saturday, source: "u1")
}

private func link(_ id: ThingID, after: ThingID?) -> Action {
    .edit(id, ThingPatch(after: after.map(Patch.set) ?? .clear))
}

/// market after laundry, bread after market.
private func chain() -> OffloadState {
    let out = run(base(), link("market", after: "camasir"), link("ekmek", after: "market"))
    precondition(out.rejected.isEmpty)
    return out.state
}

private func ids(_ things: [Thing]) -> [String] { things.map(\.id.rawValue) }

// MARK: - The stored field

@Test func aThingFromBeforeTheFieldDecodesAndAThingWithoutItEncodesAsBefore() throws {
    let old = #"{"id":"t1","title":"Duş","area":"home","kind":"thing","state":"open","when":{"none":{}}}"#
    let t = try JSONDecoder().decode(Thing.self, from: Data(old.utf8))
    #expect(t.after == nil)
    #expect(!String(decoding: try JSONEncoder().encode(t), as: UTF8.self).contains("after"), "no new key in a file without order")
    var later = t
    later.after = "t0"
    #expect(try JSONDecoder().decode(Thing.self, from: try JSONEncoder().encode(later)) == later)
}

@Test func theStateRoundTripsWithItsOrder() throws {
    let s = chain()
    let back = try JSONDecoder().decode(OffloadState.self, from: try JSONEncoder().encode(s))
    #expect(back == s && back["ekmek"]?.after == "market")
}

@Test func aFileWithLinksThatCannotBeReadLoadsWithoutThem() throws {
    var s = base()
    s["market"]?.after = "yok"        // names no thing
    s["ekmek"]?.after = "ekmek"       // itself
    s["anne"]?.after = "ders"         // a fixed entry
    s["ders"]?.after = "camasir"      // on a fixed entry
    var back = try JSONDecoder().decode(OffloadState.self, from: try JSONEncoder().encode(s))
    #expect(back.things.allSatisfy { $0.after == nil })
    // A loop loses one link; the rest of the run stays.
    s = base()
    s["camasir"]?.after = "ekmek"; s["market"]?.after = "camasir"; s["ekmek"]?.after = "market"
    back = try JSONDecoder().decode(OffloadState.self, from: try JSONEncoder().encode(s))
    #expect(back["camasir"]?.after == nil && back["market"]?.after == "camasir" && back["ekmek"]?.after == "market")
}

@Test func readingALoopNeverHangs() {
    var s = base()
    s["camasir"]?.after = "market"; s["market"]?.after = "camasir"
    #expect(Order.earlier(of: s["market"]!, in: s)?.id == "camasir")
    #expect(Order.tail(of: "camasir", in: s) == "market")
    #expect(Order.carrier(of: s["market"]!, in: s)?.id == "camasir")
    #expect(Order.rows(s.things, in: s).count == 5)
    #expect(DayView.things(s, on: today, today: today).count == 2)
}

// MARK: - The wire form

@Test func addAndEditCarryAfterAndNullClearsIt() throws {
    let add = try op(#"{"op":"add","title":"Markete git","after":"camasir"}"#)
    guard case .add(let n) = add.action else { Issue.record(); return }
    #expect(n.after == "camasir" && add.json == json(#"{"op":"add","title":"Markete git","after":"camasir"}"#))
    let set = try op(#"{"op":"edit","id":"market","after":"camasir"}"#)
    #expect(set.action == link("market", after: "camasir"))
    #expect(try Op(json: set.json) == set)
    let clear = try op(#"{"op":"edit","id":"market","after":null}"#)
    #expect(clear.action == link("market", after: nil))
    #expect(try Op(json: clear.json) == clear)
    #expect(throws: DecodeError.unknownField(op: "move", field: "after")) { try op(#"{"op":"move","id":"market","day":"2026-11-29","after":"camasir"}"#) }
    #expect(throws: DecodeError.wrongType(op: "add", field: "after", expected: "a value, not null")) { try op(#"{"op":"add","title":"x","after":null}"#) }
}

// MARK: - The reducer's rules

@Test func aNewThingAndAnExistingOneAreLinkedAndOnlyTheLaterThingChanges() {
    let added = run(base(), .add(NewThing(title: "Kargoyu al", after: "camasir")))
    #expect(added.rejected.isEmpty && added.state["n1"]?.after == "camasir")
    #expect(added.state["camasir"] == base()["camasir"], "the earlier thing's record is untouched")
    let linked = run(base(), link("market", after: "camasir"))
    #expect(linked.state["market"]?.after == "camasir")
    #expect(linked.state.things.filter { $0.id != "market" } == base().things.filter { $0.id != "market" })
    #expect(linked.undos[0].before.map(\.id) == ["market"])
    #expect(Reducer.undo(linked) == base())
}

@Test func aThingHasOneLaterThingSoANewOneGoesToTheEndOfTheRun() {
    let s = chain()
    #expect(s["market"]?.after == "camasir" && s["ekmek"]?.after == "market")
    // "after laundry" when laundry already has market and bread behind it: the end of the run.
    let out = run(s, .add(NewThing(title: "Kargoyu al", after: "camasir")), link("anne", after: "camasir"))
    #expect(out.rejected.isEmpty && out.state["n1"]?.after == "ekmek" && out.state["anne"]?.after == "n1")
    // Linking a thing where it already is changes nothing; moving it within its own run keeps what follows it.
    #expect(run(s, link("ekmek", after: "market")).state == s)
    #expect(run(s, link("market", after: "camasir")).state == s)
}

@Test func noThingComesAfterItself() {
    let s = chain()
    #expect(run(s, link("market", after: "market")).rejected == [0: .afterItself("market")])
    #expect(run(s, link("camasir", after: "ekmek")).rejected == [0: .afterItself("camasir")])
    #expect(run(s, link("camasir", after: "ekmek")).state == s)
    // Also through a closed middle: the stored links are what must not loop.
    let closed = run(s, .close("market")).state
    #expect(run(closed, link("camasir", after: "ekmek")).rejected == [0: .afterItself("camasir")])
}

@Test func onlyOpenPlainThingsAreInAnOrder() {
    #expect(run(base(), link("market", after: "ders")).rejected == [0: .notForFixedEntry("order")])
    #expect(run(base(), link("ders", after: "market")).rejected == [0: .notForFixedEntry("order")])
    #expect(run(base(), .add(NewThing(title: "Kütüphane", kind: .fixed, when: .time(today, time("17:00")), after: "market"))).rejected == [0: .notForFixedEntry("order")])
    #expect(run(base(), link("market", after: "yok")).rejected == [0: .unknownID("yok")])
    #expect(run(base(), .add(NewThing(title: "Kargoyu al", after: "yok"))).rejected == [0: .unknownID("yok")])
    let done = run(base(), .close("camasir")).state
    #expect(run(done, link("market", after: "camasir")).rejected == [0: .alreadyClosed("camasir")])
    #expect(run(chain(), link("market", after: nil)).state["market"]?.after == nil)
}

@Test func aClosedMiddleIsSkippedAndAReopenedOneIsBackInItsPlace() {
    let s = chain()
    for action in [Action.close("market"), .drop("market")] {
        let out = run(s, action)
        #expect(out.undos[0].before.map(\.id) == ["market"], "closing a thing changes no other thing's record")
        #expect(Order.earlier(of: out.state["ekmek"]!, in: out.state)?.id == "camasir", "the run survives its middle")
        #expect(ids(Order.later(of: out.state["camasir"]!, in: out.state)) == ["ekmek"])
        let back = run(out.state, .restore("market")).state
        #expect(Order.earlier(of: back["ekmek"]!, in: back)?.id == "market" && Order.earlier(of: back["market"]!, in: back)?.id == "camasir")
    }
    // The first thing closes: the next one is the first now. The last closes: nothing else changes.
    let headDone = run(s, .close("camasir")).state
    #expect(Order.earlier(of: headDone["market"]!, in: headDone) == nil && Order.earlier(of: headDone["ekmek"]!, in: headDone)?.id == "market")
    // Nothing is held back: a later thing closes before the earlier one.
    #expect(run(s, .close("ekmek")).rejected.isEmpty)
}

@Test func undoingTheAddOfAMiddleLeavesNoDanglingID() {
    let first = run(base(), .add(NewThing(title: "Kargoyu al", after: "camasir")))
    let second = run(first.state, link("market", after: "n1"))
    #expect(second.state["market"]?.after == "n1")
    // The first utterance is undone in a state that has moved on.
    let s = Reducer.undo(first, in: second.state)
    #expect(s["n1"] == nil && s["market"]?.after == "camasir")
    #expect(s.things.allSatisfy { t in t.after.map { s[$0] != nil } ?? true })
}

// MARK: - Days and lists

@Test func aLaterThingWithNoDayComesWithItsRunAndLeavesWaiting() {
    let s = chain()
    #expect(ids(DayView.things(s, on: today, today: today)) == ["camasir", "market", "ekmek"])
    #expect(ids(Views.waiting(s)) == ["anne"])
    #expect(DayView.summary(s, on: today, now: saturday).thingCount == 3)
    #expect(Views.mark(s["market"]!, today: today) == .undated, "its look is its own: it has no day")
    // The first thing moves: one record changes, and the run is on the new day.
    let moved = run(s, .move("camasir", .day(tomorrow, part: nil)))
    #expect(moved.undos[0].before.map(\.id) == ["camasir"])
    #expect(DayView.things(moved.state, on: today, today: today).isEmpty)
    #expect(ids(DayView.things(moved.state, on: tomorrow, today: today)) == ["camasir", "market", "ekmek"])
    // The first thing closes: what is left has no place and waits together.
    let done = run(s, .close("camasir")).state
    #expect(DayView.things(done, on: today, today: today).isEmpty && ids(Views.waiting(done)) == ["market", "ekmek", "anne"])
}

@Test func aThingWithADayOfItsOwnKeepsIt() {
    var s = chain()
    s = run(s, .move("market", .day(tomorrow, part: nil))).state
    #expect(ids(DayView.things(s, on: today, today: today)) == ["camasir"])
    // Bread has no day: it comes with the nearest thing before it that has one.
    #expect(ids(DayView.things(s, on: tomorrow, today: today)) == ["market", "ekmek"])
    #expect(Order.carrier(of: s["ekmek"]!, in: s)?.id == "market" && Order.carrier(of: s["market"]!, in: s) == nil)
}

@Test func anEarlierThingWithNoDayComesWithTheLaterThingsDay() {
    // "markete gitmeden önce eczaneye uğrayacağım": the market is on today, the pharmacy has no day.
    var s = base()
    s = run(s, .move("market", .day(today, part: nil)), .add(NewThing(title: "Eczaneye uğra")), link("market", after: "n1")).state
    #expect(Order.carrier(of: s["n1"]!, in: s)?.id == "market")
    #expect(ids(DayView.things(s, on: today, today: today)) == ["camasir", "market", "n1"])
    #expect(ids(Order.rows(DayView.things(s, on: today, today: today), in: s).map(\.thing)) == ["camasir", "n1", "market"])
    #expect(!ids(Views.waiting(s)).contains("n1"))
}

@Test func aRunWithNoPlaceAtAllWaitsTogether() {
    let s = run(base(), link("ekmek", after: "market")).state
    #expect(Order.carrier(of: s["ekmek"]!, in: s) == nil)
    #expect(ids(Views.waiting(s)) == ["market", "ekmek", "anne"])
    let rows = Order.rows(Views.waiting(s), in: s)
    #expect(rows.map(\.joinsBelow) == [true, false, false] && rows.map(\.joinsAbove) == [false, true, false])
}

// MARK: - Rows

@Test func aRunSitsTogetherWhereItsFirstThingSits() {
    var s = base()
    // Capture order: laundry, market, bread, mother. The run is laundry → bread → market.
    s = run(s, link("ekmek", after: "camasir"), link("market", after: "ekmek"), .move("anne", .day(today, part: nil))).state
    let rows = Order.rows(DayView.things(s, on: today, today: today), in: s)
    #expect(ids(rows.map(\.thing)) == ["camasir", "ekmek", "market", "anne"])
    #expect(rows.map(\.joinsAbove) == [false, true, true, false])
    #expect(rows.map(\.joinsBelow) == [true, true, false, false])
    #expect(rows.allSatisfy { !$0.earlierElsewhere && !$0.laterElsewhere })
    // Without any order the list is returned as it came.
    let plain = Order.rows(base().things, in: base())
    #expect(plain.map(\.thing) == base().things && plain.allSatisfy { !$0.joinsAbove && !$0.joinsBelow })
}

@Test func aRunOverTwoDaysShowsItsOpenEndsOnEachDay() {
    // Laundry today, market tomorrow, bread with it.
    let s = run(chain(), .move("market", .day(tomorrow, part: nil))).state
    let a = Order.rows(DayView.things(s, on: today, today: today), in: s)
    #expect(ids(a.map(\.thing)) == ["camasir"] && a[0].laterElsewhere && !a[0].earlierElsewhere && !a[0].joinsBelow)
    let b = Order.rows(DayView.things(s, on: tomorrow, today: today), in: s)
    #expect(ids(b.map(\.thing)) == ["market", "ekmek"])
    #expect(b[0].earlierElsewhere && b[0].joinsBelow && !b[0].joinsAbove && b[1].joinsAbove && !b[1].earlierElsewhere && !b[1].laterElsewhere)
}

@Test func aClosedThingInAListJoinsNothing() {
    let s = run(chain(), .close("market")).state
    let rows = Order.rows([s["camasir"]!, s["market"]!, s["ekmek"]!], in: s)
    #expect(ids(rows.map(\.thing)) == ["camasir", "ekmek", "market"])
    #expect(rows.map(\.joinsAbove) == [false, true, false] && rows.map(\.joinsBelow) == [true, false, false])
}

@Test func twoThingsAfterTheSameOneStillMakeOneRunInCaptureOrder() {
    // Not made by the reducer; a reopened thing or a file from elsewhere can hold it.
    var s = base()
    s["market"]?.after = "camasir"; s["ekmek"]?.after = "camasir"; s["anne"]?.after = "market"
    let rows = Order.rows(s.things.filter { $0.kind == .thing }, in: s)
    #expect(ids(rows.map(\.thing)) == ["camasir", "market", "anne", "ekmek"])
    #expect(rows.map(\.joinsAbove) == [false, true, true, true])
}
