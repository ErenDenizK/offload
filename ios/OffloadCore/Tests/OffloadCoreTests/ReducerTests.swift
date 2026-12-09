import Foundation
import Testing
@testable import OffloadCore

private let fri = Deadline(day: day("2026-12-04"), time: time("17:00"))

/// Fake data: a student's Saturday.
private func base() -> OffloadState {
    var s = OffloadState(things: [
        Thing(id: "dus", title: "Duş al", area: .home, group: "Ev", when: .day(saturday.day, part: nil)),
        Thing(id: "masa", title: "Masayı topla", area: .home, group: "Ev", when: .day(saturday.day, part: .evening)),
        Thing(id: "pasaport", title: "Pasaportu yenile", area: .official),
        Thing(id: "grup", title: "Grup toplantısı", area: .school, kind: .fixed, when: .time(saturday.day, time("17:00"))),
        Thing(id: "fizik", title: "Fizik", area: .school, kind: .fixed, when: .weekly(.tue, time("10:00")), minutes: 110),
        Thing(id: "proje", title: "Dönem projesi", area: .school, deadline: fri, work: Work(unit: .hours, total: 20)),
        Thing(id: "kira", title: "Kira", area: .official, deadline: Deadline(day: day("2026-11-20"))),
    ])
    s = Reducer.settle(s, now: saturday)
    return s
}

private func run(_ s: OffloadState, _ a: Action, at n: Now = saturday) -> Outcome {
    Reducer.reduce(s, [Op(a)], now: n, source: "u1")
}

@Test func settlePlansTheWholeWorkToItsDeadline() {
    let w = base()["proje"]!.work!
    #expect(w.shares.reduce(0) { $0 + $1.amount } == 20)
    #expect(w.shares.first?.day == saturday.day)
    #expect(w.shares.last!.day <= fri.day)
    #expect(w.shares.allSatisfy { $0.amount <= 6 && $0.amount >= 0.5 })
}

@Test func addCreatesAThingWithSourceAndDeterministicID() {
    let out = run(base(), .add(NewThing(title: "Çamaşırları as", area: .home)))
    #expect(out.rejected.isEmpty)
    let t = out.state.things.last!
    #expect(t.id == "n1")
    #expect(t.source == "u1")
    #expect(t.state == .open)
    #expect(Views.waiting(out.state).map(\.id) == ["pasaport", "n1"])
}

@Test func addWorkWithStepsPlansOneStepPerDay() {
    let out = run(base(), .add(NewThing(title: "Veri yapıları ödevi", deadline: Deadline(day: day("2026-12-03")),
                                        steps: ["Ağaç implementasyonu", "Test yazmak", "Rapor"])))
    let w = out.state.things.last!.work!
    #expect(w.unit == .steps)
    #expect(w.shares.map(\.amount) == [1, 1, 1])
    #expect(w.stepName(on: w.shares[1].day) == "Test yazmak")
}

@Test func closeTodaysShareKeepsTheRestPlanned() {
    let s = base()
    let todayShare = s["proje"]!.work!.share(on: saturday.day)!.amount
    let out = run(s, .close("proje"))
    let w = out.state["proje"]!.work!
    #expect(w.share(on: saturday.day)?.status == .closed)
    #expect(w.done == todayShare)
    #expect(w.shares.filter { $0.status == .open }.reduce(0) { $0 + $1.amount } == 20 - todayShare)
    #expect(Views.mark(out.state["proje"]!, today: saturday.day) == .shareClosed)
}

@Test func didLessMovesTheRestWithoutABehindState() {
    let out = run(base(), .closePart("proje", amount: 1))
    let t = out.state["proje"]!
    let w = t.work!
    #expect(t.state == .open)
    #expect(w.share(on: saturday.day) == Share(day: saturday.day, amount: 1, done: 1, status: .closed))
    #expect(w.shares.filter { $0.status == .open }.reduce(0) { $0 + $1.amount } == 19)
    #expect(w.shares.filter { $0.status == .open }.allSatisfy { $0.day > saturday.day })
}

@Test func notTodayOnAWorkSpreadsTodaysHours() {
    let out = run(base(), .notToday("proje"))
    let w = out.state["proje"]!.work!
    #expect(w.share(on: saturday.day)?.status == .skipped)
    #expect(w.shares.filter { $0.status == .open }.reduce(0) { $0 + $1.amount } == 20)
}

@Test func notTodayOnASmallThingHoldsItForTomorrow() {
    let out = run(base(), .notToday("masa"))
    #expect(out.state["masa"]!.when == .day(day("2026-11-29"), part: .evening))
}

@Test func restoreReopensTodaysShare() {
    let closed = run(base(), .close("proje")).state
    let out = run(closed, .restore("proje"))
    #expect(out.rejected.isEmpty)
    #expect(out.state["proje"]!.work!.share(on: saturday.day)?.status == .open)
    #expect(out.state["proje"]!.work!.done == 0)
}

@Test func closeWholeWorkEndsItAndKeepsLoggedHours() {
    let s = run(base(), .closePart("proje", amount: 2)).state
    let out = run(s, .closeWork("proje"))
    let t = out.state["proje"]!
    #expect(t.state == .done)
    #expect(t.closedOn == saturday.day)
    #expect(t.work!.done == 2)
    #expect(t.work!.shares.allSatisfy { $0.status != .open })
    #expect(Views.history(out.state).first?.things.map(\.id) == ["proje"])
}

@Test func doingAllOfTheWorkClosesIt() {
    let s = run(base(), .add(NewThing(title: "Kısa iş", deadline: Deadline(day: day("2026-11-29")), hours: 1))).state
    let out = run(s, .closePart("n1", amount: 1))
    #expect(out.state["n1"]!.state == .done)
}

@Test func aPassedDeadlineIsAFactNotAState() {
    let s = base()
    let kira = s["kira"]!
    #expect(kira.state == .open)
    #expect(Views.mark(kira, today: saturday.day) == .open)
    #expect(Views.deadlineFact(kira.deadline!, now: saturday) == .passed(daysAgo: 8))
    #expect(Views.deadlineFact(fri, now: saturday) == .daysLeft(6))
    #expect(Views.deadlines(s).map(\.id) == ["kira", "proje"])
    // A work whose deadline passed keeps its hours as a plain unplaced amount; nothing else changes.
    let late = Reducer.settle(s, now: now("2026-12-05", "10:00"))
    #expect(late["proje"]!.state == .open)
    #expect(late["proje"]!.work!.shares.filter { $0.day >= day("2026-12-05") }.isEmpty)
}

@Test func groupsAreDerived() {
    var s = base()
    #expect(Views.groups(s) == [ThingGroup(name: "Ev", ids: ["dus", "masa"])])
    s = run(s, .close("dus")).state
    #expect(Views.groups(s).isEmpty)  // a group needs two open things
}

struct ErrorCase: CustomTestStringConvertible, Sendable {
    let name: String
    let action: Action
    let error: OpError
    var testDescription: String { name }
}

private let errorCases: [ErrorCase] = [
    .init(name: "unknown id", action: .close("yok"), error: .unknownID("yok")),
    .init(name: "fixed entries pass", action: .close("grup"), error: .fixedEntry("grup")),
    .init(name: "not today on a fixed entry", action: .notToday("fizik"), error: .fixedEntry("fizik")),
    .init(name: "part on a small thing", action: .closePart("dus", amount: 1), error: .notAWork("dus")),
    .init(name: "close work on a small thing", action: .closeWork("dus"), error: .notAWork("dus")),
    .init(name: "move a work to a part of day", action: .move("proje", .day(day("2026-12-01"), part: .evening)), error: .isAWork("proje")),
    .init(name: "move into the past", action: .move("dus", .day(day("2026-11-27"), part: nil)), error: .dayInPast(day("2026-11-27"))),
    .init(name: "not today on an undated thing", action: .notToday("pasaport"), error: .notOnToday("pasaport")),
    .init(name: "restore an open thing", action: .restore("dus"), error: .notClosed("dus")),
    .init(name: "quarter hours", action: .closePart("proje", amount: 0.25), error: .badAmount(0.25)),
    .init(name: "empty title", action: .add(NewThing(title: "  ")), error: .emptyTitle),
    .init(name: "a work gets no time", action: .add(NewThing(title: "X", when: .time(saturday.day, time("20:00")), hours: 2)), error: .workHasNoDay),
    .init(name: "fixed entry with a measure", action: .add(NewThing(title: "X", kind: .fixed, when: .time(saturday.day, time("20:00")), hours: 2)),
          error: .notForFixedEntry("measure")),
    .init(name: "fixed entry without a time", action: .add(NewThing(title: "X", kind: .fixed)), error: .notForFixedEntry("no time")),
    // Found by the fuzz run against the first core:
    .init(name: "weekly on a small thing", action: .add(NewThing(title: "X", when: .weekly(.tue, time("10:00")))), error: .notForFixedEntry("weekly")),
    .init(name: "a fixed entry moved to a day without a time", action: .move("grup", .day(day("2026-11-30"), part: nil)), error: .notForFixedEntry("no time")),
    .init(name: "negative minutes", action: .edit("dus", ThingPatch(minutes: .set(-5))), error: .badAmount(-5)),
    .init(name: "huge hours (trapped the planner)", action: .add(NewThing(title: "X", deadline: fri, hours: 1e300)), error: .badAmount(1e300)),
    .init(name: "a deadline in year 9999 (froze the planner)", action: .add(NewThing(title: "X", deadline: Deadline(day: day("9999-12-31")), hours: 2)),
          error: .dayTooFar(day("9999-12-31"))),
]

@Test(arguments: errorCases)
func rejectsInvalidOperation(_ c: ErrorCase) {
    let s = base()
    let out = run(s, c.action)
    #expect(out.rejected == [0: c.error])
    #expect(out.state == s)
}

@Test func closingTwiceIsRejected() {
    let s = run(base(), .close("dus")).state
    #expect(run(s, .close("dus")).rejected == [0: .alreadyClosed("dus")])
    #expect(run(run(s, .close("proje")).state, .close("proje")).rejected == [0: .noOpenShareToday("proje")])
}

@Test func oneBadOperationDoesNotStopTheOthers() {
    let out = Reducer.reduce(base(), [Op(.close("yok")), Op(.close("dus")), Op(.say("Duş kapandı.")), Op(.say("İkinci."))], now: saturday)
    #expect(out.rejected == [0: .unknownID("yok"), 3: .duplicate("say")])
    #expect(out.state["dus"]!.state == .done)
    #expect(out.say == "Duş kapandı.")
}

@Test(arguments: ["Harika, ekledim.", "Ekledim!", "Ekledim. Başka bir şey var mı?", ""])
func rejectsAGuiltyOrLoudLine(_ line: String) {
    #expect(throws: OpError.self) { try Reducer.checkSay(line) }
}

@Test(arguments: ["Duydum.", "Diş hekimi pazartesi 16:00'ya yazıldı.", "İki rapor var, hangisi olduğunu soruyorum."])
func acceptsACalmLine(_ line: String) throws {
    try Reducer.checkSay(line)
}

/// Every operation is undoable: applying it and then its inverse gives back the same state.
private let undoActions: [Action] = [
    .add(NewThing(title: "Süt al", group: "Alışveriş")),
    .add(NewThing(title: "Lab report", deadline: Deadline(day: day("2026-12-01")), hours: 6)),
    .edit("dus", ThingPatch(title: "Kısa duş", group: .clear, note: .set("Akşam"))),
    .edit("proje", ThingPatch(deadline: .set(Deadline(day: day("2026-12-02"))), hours: 16)),
    .edit("pasaport", ThingPatch(hours: 3)),
    .close("dus"), .close("proje"),
    .closePart("proje", amount: 1.5),
    .notToday("proje"), .notToday("masa"),
    .move("dus", .time(day("2026-11-30"), time("09:00"))),
    .drop("proje"), .drop("grup"),
    .closeWork("proje"),
]

@Test(arguments: undoActions)
func undoRoundTrips(_ a: Action) throws {
    let s = base()
    let (next, undo) = try Reducer.apply(a, to: s, now: saturday)
    #expect(next != s)
    #expect(Reducer.undo(undo, in: next) == s)
}

@Test func undoRoundTripsForRestoreAndWholeUtterances() throws {
    let closed = run(base(), .close("proje")).state
    let (reopened, undo) = try Reducer.apply(.restore("proje"), to: closed, now: saturday)
    #expect(Reducer.undo(undo, in: reopened) == closed)

    let s = base()
    let out = Reducer.reduce(s, [Op(.close("dus")), Op(.add(NewThing(title: "Annemi ara"))), Op(.closePart("proje", amount: 1))], now: saturday)
    #expect(out.undos.count == 3)
    #expect(Reducer.undo(out) == s)
}

@Test func stateIsCodable() throws {
    let s = run(base(), .closePart("proje", amount: 1)).state
    let data = try JSONEncoder().encode(s)
    #expect(try JSONDecoder().decode(OffloadState.self, from: data) == s)
}

@Test func clearingADeadlineRemovesThePlan() {
    let out = run(base(), .edit("proje", ThingPatch(deadline: .clear)))
    #expect(out.state["proje"]!.work!.shares.filter { $0.status == .open }.isEmpty)
    #expect(out.state["proje"]!.work!.unplaced(from: saturday.day) == 20)
}

@Test func aNewTimedEntryRePlansTheWorksAroundIt() {
    let s = base()
    let before = s["proje"]!.work!.share(on: saturday.day)!.amount
    let out = run(s, .add(NewThing(title: "Sinema", kind: .fixed, when: .time(saturday.day, time("13:00")), minutes: 600)))
    let after = out.state["proje"]!.work!.share(on: saturday.day)?.amount ?? 0
    #expect(after < before)
    #expect(out.state["proje"]!.work!.shares.filter { $0.status == .open }.reduce(0) { $0 + $1.amount } == 20)
}

@Test func aFarDeadlineIsPlannedOverAWindowQuickly() {
    let out = run(base(), .add(NewThing(title: "Tez", deadline: Deadline(day: day("2030-06-01")), hours: 300)))
    let w = out.state.things.last!.work!
    #expect(w.shares.last!.day < saturday.day.adding(days: Reducer.planningDays))
    #expect(w.shares.reduce(0) { $0 + $1.amount } + w.unplaced(from: saturday.day) == 300)
}

// MARK: - A picked day (no deadline, no time)

@Test func bugunPicksADayThatRollsIntoTodayAsAFact() {
    let picked = run(OffloadState(), .add(NewThing(title: "Staj maili", when: .day(saturday.day, part: nil)))).state
    let t = picked.things[0]
    #expect(t.pickedFor == saturday.day && t.when == .none && t.schedule == .day(saturday.day, part: nil))
    #expect(Views.waiting(picked).isEmpty)
    // Two days later it is still on today, open, with no state of its own: the passed day is only a fact.
    let monday = now("2026-11-30", "09:00")
    #expect(DayView.things(picked, on: monday.day, today: monday.day).map(\.id) == [t.id])
    #expect(DayView.things(picked, on: day("2026-12-01"), today: monday.day).isEmpty)
    #expect(Views.mark(picked[t.id]!, today: monday.day) == .open)
    // "Bugün değil" moves the picked day on; undo is exact.
    let out = Reducer.reduce(picked, [Op(.notToday(t.id))], now: monday)
    #expect(out.state[t.id]!.pickedFor == day("2026-12-01"))
    #expect(Reducer.undo(out) == picked)
    // A time replaces the picked day.
    #expect(run(picked, .move(t.id, .time(day("2026-11-29"), time("10:00")))).state[t.id]!.pickedFor == nil)
}

@Test func aPassedDeadlineIsInToday() {
    let s = OffloadState(things: [Thing(id: "burs", title: "Burs formu", deadline: Deadline(day: day("2026-11-22")))])
    #expect(DayView.things(s, on: saturday.day, today: saturday.day).map(\.id) == ["burs"])
    #expect(DayView.summary(s, on: saturday.day, now: saturday).thingCount == 1)
}

@Test func aStepsWorkWithoutADeadlineHasAShareOnlyOnItsPickedDay() {
    let add = Reducer.reduce(OffloadState(), [Op(.add(NewThing(title: "Lab raporu", steps: ["Veri", "Grafik"])))], now: saturday)
    let id = add.state.things[0].id
    #expect(add.state[id]!.work!.shares.isEmpty)
    let picked = Reducer.reduce(add.state, [Op(.move(id, .day(saturday.day, part: nil)))], now: saturday, utterance: "u1")
    #expect(picked.state[id]!.work!.share(on: saturday.day) == Share(day: saturday.day, amount: 2))
    #expect(DayView.things(picked.state, on: saturday.day, today: saturday.day).map(\.id) == [id])
    // Replayed, nothing changes; undone, exactly as before.
    #expect(Reducer.reduce(picked.state, [Op(.move(id, .day(saturday.day, part: nil)))], now: saturday, utterance: "u1").state == picked.state)
    #expect(Reducer.undo(picked) == add.state)
    // Not today: the share and the picked day move to tomorrow.
    let skipped = run(picked.state, .notToday(id)).state
    #expect(skipped[id]!.pickedFor == day("2026-11-29"))
    #expect(skipped[id]!.work!.shares.filter { $0.status == .open }.map(\.day) == [day("2026-11-29")])
    // Picked for a day that passed, it is today's share once the app settles.
    let later = now("2026-12-01", "09:00")
    #expect(Reducer.settle(skipped, now: later)[id]!.work!.share(on: later.day)?.amount == 2)
    // A work still gets no time or part of day.
    #expect(run(picked.state, .move(id, .time(saturday.day, time("20:00")))).rejected == [0: .isAWork(id)])
}

/// His choice of reminder for one thing (decision log §74): set by add and edit, cleared by null.
@Test func addAndEditCarryHisReminderChoice() throws {
    let added = Reducer.reduce(base(), [try op(#"{"op":"add","title":"Dişçiyi ara","day":"2026-11-29","time":"11:00","remind_minutes":30,"remind_said":"yarım saat önce"}"#)], now: saturday)
    let id = try #require(added.state.things.last?.id)
    #expect(added.state[id]?.remindMinutes == 30 && added.rejected.isEmpty)
    let never = Reducer.reduce(added.state, [Op(.edit(id, ThingPatch(remind: .set(-1))))], now: saturday).state
    #expect(never[id]?.remindMinutes == -1)
    #expect(Reducer.reduce(never, [Op(.edit(id, ThingPatch(remind: .clear)))], now: saturday).state[id]?.remindMinutes == nil)
    // Other edits leave it as it is.
    #expect(Reducer.reduce(never, [Op(.edit(id, ThingPatch(note: .set("x"))))], now: saturday).state[id]?.remindMinutes == -1)
    // A value the decoder would refuse is refused by the reducer too.
    #expect(Reducer.reduce(never, [Op(.edit(id, ThingPatch(remind: .set(-5))))], now: saturday).rejected == [0: .badAmount(-5)])
}
