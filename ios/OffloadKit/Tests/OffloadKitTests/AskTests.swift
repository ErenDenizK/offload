import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

// Notifications that ask (decision log §91, docs/research/asking_notifications_proposal_2026-12-10.md).
// Fake things only. Saturday 28 November 2026; the slot is 20:30.

private func fixed(_ id: String, _ title: String, _ d: String, _ t: String, minutes: Int? = nil) -> Thing {
    Thing(id: ThingID(id), title: title, kind: .fixed, when: .time(day(d), time(t)), minutes: minutes)
}

private func plain(_ id: String, _ title: String, _ d: String, _ t: String) -> Thing {
    Thing(id: ThingID(id), title: title, when: .time(day(d), time(t)))
}

private let dentist = plain("t1", "Dişçiyi ara", "2026-11-28", "11:00")
private let on = AskHistory(on: true)

private func ask(_ things: [Thing], _ n: Now = saturday, history: AskHistory = on, reminders: ReminderSettings = .init(),
                 shown: [String] = [], day: DaySettings = .init()) -> PlannedAsk? {
    AskPlan.plan(OffloadState(things: things), now: n, history: history, reminders: reminders, shownOffers: shown, day: day)
}

/// Sunday holds a rehearsal from 08:30 to 22:30 and five small things: it does not fit (as in the offer tests).
private func fullTomorrow() -> OffloadState {
    let tomorrow = day("2026-11-29")
    let out = Reducer.reduce(OffloadState(), ([.add(NewThing(title: "Prova", kind: .fixed, when: .time(tomorrow, time("08:30")), minutes: 840))]
        + ["Duş", "Masa", "Çamaşır", "Market", "Kargo"].map { .add(NewThing(title: $0, when: .day(tomorrow, part: nil))) }).map { Op($0) }, now: saturday)
    precondition(out.rejected.isEmpty)
    return out.state
}

private func askFull(_ n: Now = saturday, history: AskHistory = on, shown: [String] = []) -> PlannedAsk? {
    AskPlan.plan(fullTomorrow(), now: n, history: history, reminders: .init(), shownOffers: shown)
}

// MARK: - A passed hour: what is asked, and when

@Test func aPlainThingWhoseHourGotNoAnswerIsAskedAboutAtTheEveningSlot() throws {
    let a = try #require(ask([dentist]))
    #expect(a.kind == .passed && a.thing == "t1" && a.day == day("2026-11-28") && a.time == time("20:30"))
    #expect(a.fireDate == date("2026-11-28", "20:30"))
    #expect(a.line == .stillHere(title: "Dişçiyi ara", time: time("11:00")))
    #expect(a.from == .time(day("2026-11-28"), time("11:00")) && a.to == .time(day("2026-11-29"), time("11:00")))
    #expect(a.actions == [.tomorrow, .close] && a.passive)
    #expect(a.id.hasPrefix("a-2026-11-28-passed-t1-"))
    #expect(a.kind.category == "ask.passed" && a.actions.map(\.rawValue) == ["ask.tomorrow", "ask.close"])
}

@Test func theSameStateGivesTheSameAskAndChangedWordsGiveANewId() throws {
    let a = try #require(ask([dentist]))
    // Planned in the morning, before its hour, it is the same ask: the app keeps one request.
    #expect(ask([dentist], now("2026-11-28", "09:00")) == a)
    var renamed = dentist
    renamed.title = "Dişçiyi ara, randevu al"
    #expect(ask([renamed])?.id != a.id)
}

@Test func theEarlierOfTwoPassedHoursIsAsked() {
    let a = ask([plain("t2", "Kargoyu gönder", "2026-11-28", "15:00"), dentist])
    #expect(a?.thing == "t1")
}

@Test func theHourMustLieAnHourBeforeTheSlot() {
    #expect(ask([plain("t1", "Eczane", "2026-11-28", "19:30")]) != nil)
    #expect(ask([plain("t1", "Eczane", "2026-11-28", "19:31")]) == nil)
}

@Test func nothingForWhatIsNotAPlainOpenThingWithAnHourToday() {
    var closed = dentist
    closed.state = .done
    var dropped = dentist
    dropped.state = .dropped
    var dueTomorrow = dentist
    dueTomorrow.deadline = Deadline(day: day("2026-11-29"))
    let none: [Thing] = [
        fixed("f1", "Danışman", "2026-11-28", "11:00"),                                  // a fixed entry passes by itself
        Thing(id: "k1", title: "Proje", work: Work(unit: .hours, total: 4)),              // a work
        Thing(id: "d1", title: "Akşam", when: .day(day("2026-11-28"), part: .evening)),   // no hour
        Thing(id: "d2", title: "Bekleyen"),
        plain("p1", "Dünkü", "2026-11-27", "11:00"),                                      // its hour was on another day
        plain("p2", "Yarınki", "2026-11-29", "11:00"),
        closed, dropped,
        dueTomorrow,                                                                      // tomorrow 11:00 would lie past its deadline
    ]
    for t in none { #expect(ask([t]) == nil, "\(t.title)") }
}

@Test func nothingWhenItsReminderWasNotTheOneAtItsHour() {
    var never = dentist
    never.remindMinutes = -1
    #expect(ask([never]) == nil, "he said not to be told about it")
    var before = dentist
    before.remindMinutes = 30
    #expect(ask([before]) == nil, "told half an hour before: no Kapat, no Sonra to leave unanswered")
    #expect(ask([dentist, plain("t2", "Kargoyu gönder", "2026-11-28", "11:20")]) == nil, "merged reminders carry no buttons")
    // The day's cap of four cut its reminder: it was never told.
    let four = [("f1", "09:30"), ("f2", "11:30"), ("f3", "13:30"), ("f4", "15:30")].map { fixed($0.0, "Ders", "2026-11-28", $0.1) }
    #expect(ask(four + [plain("t1", "Eczane", "2026-11-28", "18:00")]) == nil)
    #expect(ask(Array(four.prefix(3)) + [plain("t1", "Eczane", "2026-11-28", "18:00")]) != nil)
}

@Test func sonraIsAnAnswer() {
    var h = on
    h.snoozed = [.init(thing: "t1", day: day("2026-11-28"), time: time("11:01"))]
    #expect(ask([dentist], history: h) == nil)
    // Another thing is still asked about; yesterday's "Sonra" means nothing today.
    #expect(ask([dentist, plain("t2", "Kargoyu gönder", "2026-11-28", "15:00")], history: h)?.thing == "t2")
    h.snoozed = [.init(thing: "t1", day: day("2026-11-27"), time: time("11:01"))]
    #expect(ask([dentist], history: h) != nil)
}

// MARK: - The limits, one by one

@Test func theSwitchIsOffByDefaultAndOffPlansNothing() {
    #expect(!AskHistory().on)
    #expect(ask([dentist], history: AskHistory()) == nil)
    #expect(AskPlan.plan(fullTomorrow(), now: saturday, history: AskHistory(), reminders: .init()) == nil)
}

@Test func nothingWhileRemindersAreOff() {
    #expect(ask([dentist], reminders: ReminderSettings(enabled: false)) == nil)
    #expect(AskPlan.plan(fullTomorrow(), now: saturday, history: on, reminders: ReminderSettings(enabled: false)) == nil)
}

@Test func atMostOneADay() {
    var h = on
    h.sent = [.init(day: day("2026-11-28"), kind: .full, thing: "x1", answer: .declined)]
    #expect(ask([dentist], history: h) == nil)
    h.sent = [.init(day: day("2026-11-27"), kind: .full, thing: "x1", answer: .declined)]
    #expect(ask([dentist], history: h) != nil)
}

@Test func atMostThreeInAnySevenDays() {
    var h = on
    h.sent = ["2026-11-22", "2026-11-24", "2026-11-26"].enumerated().map { .init(day: day($0.element), kind: .passed, thing: ThingID("x\($0.offset)"), answer: .applied) }
    #expect(ask([dentist], history: h) == nil, "22, 24 and 26 are inside the seven days that end on the 28th")
    h.sent[0].day = day("2026-11-21")
    #expect(ask([dentist], history: h) != nil)
}

@Test func oneAskPerThingEver() {
    var h = on
    h.sent = [.init(day: day("2026-09-01"), kind: .passed, thing: "t1")]
    #expect(ask([dentist], history: h) == nil)
    #expect(ask([dentist, plain("t2", "Kargoyu gönder", "2026-11-28", "15:00")], history: h)?.thing == "t2")
    // The same holds for the thing a full day would move on.
    h.sent = [.init(day: day("2026-09-01"), kind: .full, thing: "n6", answer: .declined)]
    #expect(askFull(history: h) == nil)
}

@Test func neverASecondWhileOneThatFiredWaits() throws {
    var h = on
    h.pending = try #require(ask([plain("t9", "Eczane", "2026-11-27", "10:00")], now("2026-11-27", "12:00")))
    // Friday's ask fired and was not answered; he has not opened the app: Saturday asks nothing.
    #expect(ask([dentist], history: h) == nil)
    // One that has not fired yet is only a plan: it is made again from the state.
    h.pending = try #require(ask([dentist]))
    #expect(ask([dentist], history: h) == h.pending)
    #expect(ask([dentist], now("2026-11-28", "20:30"), history: h) == nil)
}

@Test func threeQuietAsksInARowTurnThatKindOffAndOnlyThatKind() {
    var h = on
    h.quiet = ["passed": 2]
    #expect(ask([dentist], history: h) != nil)
    h.quiet = ["passed": 3]
    #expect(ask([dentist], history: h) == nil)
    #expect(askFull(history: h)?.kind == .full, "the other kind still asks")
    h.quiet = ["full": 3]
    #expect(askFull(history: h) == nil)
    #expect(ask([dentist], history: h)?.kind == .passed)
}

@Test func onlyTheOneEveningSlotAndNeverInTheQuietHours() {
    #expect(AskPlan.slot() == time("20:30"))
    #expect(AskPlan.slot(DaySettings(nightStart: time("23:30"))) == time("22:00"))
    // A night that starts so early that the slot would fall before his day begins: no slot, no ask.
    let early = DaySettings(nightStart: time("09:00"))
    #expect(AskPlan.slot(early) == nil)
    #expect(ask([plain("t1", "Erken", "2026-11-28", "06:00")], now("2026-11-28", "06:30"), day: early) == nil)
    // Whenever it is planned, it fires at the slot, silently, and never once the slot has passed.
    for t in ["00:30", "09:00", "20:29"] { #expect(ask([dentist], now("2026-11-28", t))?.time == time("20:30"), "\(t)") }
    for t in ["20:30", "21:00", "23:59"] { #expect(ask([dentist], now("2026-11-28", t)) == nil, "\(t)") }
    #expect(ask([dentist])?.passive == true)
}

@Test func aFixedEntryOverTheSlotOrAReminderNearItLeavesTheEveningAlone() {
    #expect(ask([dentist, fixed("f1", "Yemek", "2026-11-28", "20:00", minutes: 60)]) == nil, "an entry covers 20:30")
    #expect(ask([dentist, fixed("f1", "Kahve", "2026-11-28", "19:00", minutes: 60)]) != nil, "it ended at 20:00, its reminder was at 18:30")
    #expect(ask([dentist, fixed("f1", "Film", "2026-11-28", "21:00")]) == nil, "its reminder fires at 20:30")
    #expect(ask([dentist, fixed("f1", "Film", "2026-11-28", "21:30")]) == nil, "its reminder fires at 21:00, thirty minutes after")
    #expect(ask([dentist, fixed("f1", "Film", "2026-11-28", "22:00")]) != nil, "21:30 is an hour away")
    // The one repeat after "Sonra" on another thing, an hour after the tap.
    var h = on
    h.snoozed = [.init(thing: "t2", day: day("2026-11-28"), time: time("19:40"))]
    #expect(ask([dentist], history: h) == nil)
    h.snoozed = [.init(thing: "t2", day: day("2026-11-28"), time: time("15:00"))]
    #expect(ask([dentist], history: h) != nil)
}

// MARK: - Tomorrow does not fit

@Test func aFullTomorrowIsAskedAboutWithTheOpeningOffersOwnMove() throws {
    let a = try #require(askFull())
    #expect(a.kind == .full && a.thing == "n6" && a.time == time("20:30") && a.day == day("2026-11-28"))
    #expect(a.line == .tomorrowDoesNotFit(moving: "Kargo"))
    #expect(a.from == .day(day("2026-11-29"), part: nil) && a.to == .day(day("2026-11-30"), part: nil))
    #expect(a.actions == [.move, .leave] && a.kind.category == "ask.full" && a.passive)
    #expect(a.id.hasPrefix("a-2026-11-28-full-n6-"))
    // It is what the offer would say that night, thing and move.
    let offer = try #require(Offers.first(fullTomorrow(), now: now("2026-11-28", "22:30"), lastSeen: nil))
    #expect(offer.kind == .dayDoesNotFit(moving: "Kargo") && offer.draft?.ops.map(\.action) == [.move("n6", a.to)])
}

@Test func noAskAboutTomorrowWhenItFitsOrTheOfferWasShownOrAnotherOfferComesFirst() {
    #expect(ask([Thing(id: "d1", title: "Duş", pickedFor: day("2026-11-29"))]) == nil, "a light tomorrow")
    #expect(askFull(shown: ["day-2026-11-29@2026-11-28"]) == nil, "the app already asked this today")
    #expect(askFull(shown: ["day-2026-11-28@2026-11-28"]) != nil, "an offer about another day does not count")
    // A deadline tomorrow whose work does not fit is the opening offer's first line: code has no move for it.
    let withDeadline = Reducer.reduce(fullTomorrow(), [Op(.add(NewThing(title: "Rapor", deadline: Deadline(day: day("2026-11-29")), hours: 40)))], now: saturday).state
    #expect(AskPlan.plan(withDeadline, now: saturday, history: on, reminders: .init()) == nil)
}

@Test func aPassedHourGoesBeforeAFullTomorrow() {
    var s = fullTomorrow()
    s.things.append(dentist)
    #expect(AskPlan.plan(s, now: saturday, history: on, reminders: .init())?.kind == .passed)
}

// MARK: - What an answer may do

@Test func anAnswerStandsForOneOperationOnOnePlainThing() throws {
    let a = try #require(ask([dentist]))
    let s = OffloadState(things: [dentist])
    #expect(AskPlan.ops(for: .tomorrow, of: a, in: s, now: saturday)?.map(\.action) == [.move("t1", .time(day("2026-11-29"), time("11:00")))])
    #expect(AskPlan.ops(for: .close, of: a, in: s, now: saturday)?.map(\.action) == [.close("t1")])
    #expect(AskPlan.ops(for: .move, of: a, in: s, now: saturday) == nil, "a button of the other kind")
    #expect(AskPlan.ops(for: .leave, of: a, in: s, now: saturday) == nil)
    let b = try #require(askFull())
    #expect(AskPlan.ops(for: .leave, of: b, in: fullTomorrow(), now: saturday) == [])
    #expect(AskPlan.ops(for: .move, of: b, in: fullTomorrow(), now: saturday)?.map(\.action) == [.move("n6", .day(day("2026-11-30"), part: nil))])
}

@Test func anAnswerNeverTouchesAWorkAndNeverDrops() throws {
    // Even an ask that names a work (none is ever planned) gives no operation.
    var a = try #require(ask([dentist]))
    let work = Reducer.reduce(OffloadState(), [Op(.add(NewThing(title: "Proje", hours: 4)))], now: saturday).state
    a.thing = "n1"; a.title = "Proje"; a.from = work["n1"]!.schedule
    #expect(AskPlan.ops(for: .tomorrow, of: a, in: work, now: saturday) == nil)
    #expect(AskPlan.ops(for: .close, of: a, in: work, now: saturday) == nil)
    // No button of any ask is a drop.
    let every = [try #require(ask([dentist])), try #require(askFull())]
    for x in every {
        for action in x.actions {
            let state = x.kind == .passed ? OffloadState(things: [dentist]) : fullTomorrow()
            for op in AskPlan.ops(for: action, of: x, in: state, now: saturday) ?? [] {
                if case .drop = op.action { Issue.record("a drop") }
            }
        }
    }
}

// MARK: - Through the Session

private func decoded(_ s: Snapshot) throws -> Snapshot {
    try JSONDecoder.offload.decode(Snapshot.self, from: try JSONEncoder.offload.encode(s))
}

/// The app after a launch: the reminder settings are given, then it opens.
private func opened(_ state: OffloadState, at d: Date, asks: AskHistory? = on) -> Session {
    var s = Session(Snapshot(state: state, asks: asks))
    _ = s.handle(.reminders(.init()), at: d)
    _ = s.handle(.appeared, at: d)
    return s
}

/// A background launch for a notification's button: the file is read, the answer applied; the app does not open.
private func answered(_ s: Session, _ id: String, _ action: AskAction, at d: Date) throws -> (Session, [Session.Effect]) {
    var cold = Session(try decoded(s.snapshot))
    _ = cold.handle(.reminders(.init()), at: d)
    let effects = cold.handle(.askAnswered(id: id, action), at: d)
    return (cold, effects)
}

private let noon = date("2026-11-28", "12:40")
private let evening = date("2026-11-28", "20:35")

@Test func nothingIsAskedUntilHeTurnsTheSwitchOn() {
    var s = opened(OffloadState(things: [dentist]), at: noon, asks: nil)
    #expect(s.ask == nil && !s.asking)
    #expect(s.snapshot.asks == nil, "a file of someone who never turned it on has no trace of it")
    #expect(s.handle(.asking(true), at: noon) == [.persist])
    #expect(s.asking && s.ask?.thing == "t1")
    #expect(s.handle(.asking(true), at: noon).isEmpty)
    // Off again: the ask that had not fired is withdrawn, and the file is as it was.
    _ = s.handle(.asking(false), at: noon)
    #expect(s.ask == nil && s.snapshot.asks == nil)
}

@Test func withoutTheReminderSettingsNothingIsAsked() {
    var s = Session(Snapshot(state: OffloadState(things: [dentist]), asks: on))
    _ = s.handle(.appeared, at: noon)
    #expect(s.ask == nil)
    #expect(s.handle(.reminders(.init()), at: noon) == [.persist])
    #expect(s.ask?.thing == "t1")
    #expect(s.handle(.reminders(.init()), at: noon).isEmpty, "nothing changed, nothing to save")
    #expect(s.handle(.reminders(ReminderSettings(enabled: false)), at: noon) == [.persist])
    #expect(s.ask == nil)
}

@Test func yarinaAlMovesItToTheSameHourTomorrowAndTheNextOpenOffersGeriAl() throws {
    let state = OffloadState(things: [dentist])
    let s = opened(state, at: noon)
    let a = try #require(s.ask)
    let (t, effects) = try answered(s, a.id, .tomorrow, at: evening)
    #expect(effects == [.persist])
    #expect(t.state["t1"]?.when == .time(day("2026-11-29"), time("11:00")))
    #expect(ReminderPlan.plan(t.state, now: now("2026-11-28", "20:35")).contains { $0.things == ["t1"] && $0.day == day("2026-11-29") && $0.kind == .atHour },
            "it gets a reminder at its new hour")
    #expect(t.ask == nil && t.askNotice == nil && !t.canUndo, "a background answer shows nothing by itself")
    // He opens the app later that evening, from a cold start.
    var u = Session(try decoded(t.snapshot))
    _ = u.handle(.reminders(.init()), at: date("2026-11-28", "21:30"))
    _ = u.handle(.appeared, at: date("2026-11-28", "21:30"))
    #expect(u.askNotice?.result == .moved && u.askNotice?.title == "Dişçiyi ara" && u.canUndoAsk && u.canUndo)
    #expect(u.undoExpiresAt == date("2026-11-29", "00:00").addingTimeInterval(-0.001))
    #expect(u.handle(.undo, at: date("2026-11-28", "23:10")) == [.persist])
    #expect(u.state == state, "undo restores the exact state")
    #expect(u.askNotice == nil && !u.canUndoAsk && u.line == .undone)
    #expect(u.ask == nil, "taken back or not, a thing is asked about once")
}

@Test func kapatClosesItAndUndoReopensIt() throws {
    let state = OffloadState(things: [dentist, Thing(id: "d2", title: "Bekleyen")])
    let s = opened(state, at: noon)
    var (t, _) = try answered(s, try #require(s.ask).id, .close, at: evening)
    #expect(t.state["t1"]?.state == .done && t.state["d2"] == state["d2"])
    _ = t.handle(.appeared, at: date("2026-11-28", "22:10"))
    #expect(t.askNotice?.result == .closed && t.canUndoAsk)
    _ = t.handle(.undo, at: date("2026-11-28", "22:11"))
    #expect(t.state == state)
}

@Test func theSameAnswerDeliveredTwiceAppliesOnce() throws {
    let s = opened(OffloadState(things: [dentist]), at: noon)
    let id = try #require(s.ask).id
    var (t, _) = try answered(s, id, .close, at: evening)
    let once = t.snapshot
    #expect(t.handle(.askAnswered(id: id, .close), at: evening.addingTimeInterval(1)).isEmpty)
    #expect(t.handle(.askAnswered(id: id, .tomorrow), at: evening.addingTimeInterval(2)).isEmpty)
    #expect(t.snapshot == once)
    // And from another cold start of the same file.
    let (v, again) = try answered(t, id, .close, at: evening.addingTimeInterval(3))
    #expect(again.isEmpty && v.snapshot == once)
    #expect(once.state.appliedUtterances.contains("ask-" + id))
}

@Test func anAnswerToAnythingButThePendingAskDoesNothing() throws {
    var s = opened(OffloadState(things: [dentist]), at: noon)
    let a = try #require(s.ask)
    let before = s.snapshot
    #expect(s.handle(.askAnswered(id: "a-2026-11-20-passed-t1-00000000", .close), at: evening).isEmpty, "an old notification")
    #expect(s.handle(.askAnswered(id: a.id, .move), at: evening).isEmpty, "a button of the other kind")
    #expect(s.handle(.askAnswered(id: a.id, .leave), at: evening).isEmpty)
    #expect(s.snapshot == before)
    // The switch turned off after it fired: its button does nothing either.
    _ = s.handle(.asking(false), at: evening)
    #expect(s.handle(.askAnswered(id: a.id, .close), at: evening).isEmpty && s.state["t1"]?.state == .open)
}

@Test(arguments: [0, 1, 2])
func aThingThatChangedSinceTheAskMakesTheAnswerStale(_ how: Int) throws {
    var s = opened(OffloadState(things: [dentist]), at: noon)
    let a = try #require(s.ask)
    // The ask fired at 20:30; then, in the app still open, he changes the thing himself.
    let change: Action = [.close("t1"), .move("t1", .time(day("2026-11-30"), time("09:00"))), .edit("t1", ThingPatch(title: "Dişçiye git"))][how]
    #expect(s.handle(.choose("t1", change), at: evening) == [.persist])
    #expect(s.ask == a, "one that fired is not replaced")
    let changed = s.state
    for action in a.actions {
        var (t, effects) = try answered(s, a.id, action, at: evening.addingTimeInterval(60))
        #expect(effects == [.persist] && t.state == changed, "nothing changes")
        _ = t.handle(.appeared, at: evening.addingTimeInterval(120))
        #expect(t.askNotice?.result == .stale && t.askNotice?.title == "Dişçiyi ara" && !t.canUndoAsk && !t.canUndo)
        #expect(t.snapshot.asks?.quiet.isEmpty == true, "he answered: it is not counted as silence")
    }
}

@Test func yarinaAlTheNextMorningAppliesUntilThatHourPasses() throws {
    let s = opened(OffloadState(things: [dentist]), at: noon)
    let a = try #require(s.ask)
    let (early, _) = try answered(s, a.id, .tomorrow, at: date("2026-11-29", "09:00"))
    #expect(early.state["t1"]?.when == .time(day("2026-11-29"), time("11:00")), "the target, today 11:00, is still ahead")
    var (late, effects) = try answered(s, a.id, .tomorrow, at: date("2026-11-29", "12:00"))
    #expect(effects == [.persist] && late.state["t1"]?.when == dentist.when, "the target passed: nothing moves")
    _ = late.handle(.appeared, at: date("2026-11-29", "12:05"))
    #expect(late.askNotice?.result == .stale)
    // "Kapat" has no target: it still closes the thing he was asked about, while that thing is as it was.
    let (closed, _) = try answered(s, a.id, .close, at: date("2026-11-29", "12:00"))
    #expect(closed.state["t1"]?.state == .done)
}

@Test func heClosedItHimselfBeforeTheSlotAndTheAskIsGone() throws {
    var s = opened(OffloadState(things: [dentist]), at: noon)
    #expect(s.ask != nil)
    _ = s.handle(.choose("t1", .close("t1")), at: date("2026-11-28", "19:00"))
    #expect(s.ask == nil)
    #expect(s.snapshot.asks?.sent.isEmpty == true, "it never fired: it is not counted")
    // "Sonra" on its reminder is an answer too.
    var u = opened(OffloadState(things: [dentist]), at: date("2026-11-28", "09:00"))
    #expect(u.ask != nil)
    #expect(u.handle(.remindedLater("t1"), at: date("2026-11-28", "11:01")) == [.persist])
    #expect(u.ask == nil)
}

@Test func anAskThatIsNotAnsweredLeavesNoTraceHeCanSee() throws {
    var s = opened(OffloadState(things: [dentist]), at: noon)
    let a = try #require(s.ask)
    let line = s.line
    // No open that evening. The next morning he opens the app.
    s = Session(try decoded(s.snapshot))
    _ = s.handle(.reminders(.init()), at: date("2026-11-29", "09:00"))
    #expect(s.ask == a, "until he opens the app, the one that fired is the only one")
    _ = s.handle(.appeared, at: date("2026-11-29", "09:00"))
    #expect(s.ask == nil && s.askNotice == nil && !s.canUndo && s.line == line && s.lastChanges == nil)
    #expect(s.state["t1"] == dentist, "the thing rolls as usual, as it was said")
    #expect(DayView.things(s.state, on: day("2026-11-29"), today: day("2026-11-29")).map(\.id) == ["t1"])
    // Only the counts the limits need.
    let h = try #require(s.snapshot.asks)
    #expect(h.sent == [.init(day: day("2026-11-28"), kind: .passed, thing: "t1")] && h.quiet == ["passed": 1] && h.pending == nil && h.notice == nil)
    let stored = String(decoding: try JSONEncoder.offload.encode(h), as: UTF8.self)
    #expect(!stored.contains("Dişçi"), "not even its title is kept")
}

@Test func noAskWithoutAnOpen() throws {
    // Friday's ask fired. Saturday and Sunday have things of their own, and the app is never opened.
    let things = [plain("t0", "Eczane", "2026-11-27", "10:00"), dentist, plain("t2", "Kargoyu gönder", "2026-11-29", "10:00")]
    var s = opened(OffloadState(things: things), at: date("2026-11-27", "12:00"))
    let friday = try #require(s.ask)
    for d in ["2026-11-28", "2026-11-29", "2026-11-30"] {
        s = Session(try decoded(s.snapshot))
        // Whatever reaches the Session without an open (a settings change, a late duplicate answer) plans nothing new.
        _ = s.handle(.reminders(.init()), at: date(d, "12:00"))
        _ = s.handle(.remindedLater("t2"), at: date(d, "12:00"))
        #expect(s.ask == friday, "\(d)")
    }
    #expect(s.snapshot.asks?.sent.isEmpty == true)
}

@Test func threeUnansweredTurnTheKindOffAndTheSwitchBringsItBack() throws {
    var state = OffloadState()
    // Four days in a row and one a week later, each with a thing at 11:00; he opens every morning and never answers.
    for (k, d) in ["2026-11-23", "2026-11-24", "2026-11-25", "2026-11-26", "2026-12-02"].enumerated() {
        state.things.append(plain("t\(k)", "Şey \(k)", d, "11:00"))
    }
    var s = Session(Snapshot(state: state, asks: on))
    var planned: [String] = []
    for d in ["2026-11-23", "2026-11-24", "2026-11-25", "2026-11-26"] {
        _ = s.handle(.reminders(.init()), at: date(d, "09:00"))
        _ = s.handle(.appeared, at: date(d, "09:00"))
        if let a = s.ask { planned.append(a.thing.rawValue) }
    }
    #expect(planned == ["t0", "t1", "t2"], "the fourth day: three in seven days")
    // A week on the weekly count is clear, but the kind has gone quiet for good.
    _ = s.handle(.appeared, at: date("2026-12-02", "09:00"))
    #expect(s.ask == nil && s.snapshot.asks?.quiet == ["passed": 3])
    #expect(s.askNotice == nil && s.line == nil, "without a word")
    // Off and on again brings it back.
    _ = s.handle(.asking(false), at: date("2026-12-02", "09:01"))
    _ = s.handle(.asking(true), at: date("2026-12-02", "09:02"))
    #expect(s.ask?.thing == "t4")
}

@Test func anAnswerEndsTheQuietRun() throws {
    var h = on
    h.quiet = ["passed": 2]
    let s = opened(OffloadState(things: [dentist]), at: noon, asks: h)
    let (t, _) = try answered(s, try #require(s.ask).id, .close, at: evening)
    #expect(t.snapshot.asks?.quiet.isEmpty == true)
    #expect(t.snapshot.asks?.sent == [.init(day: day("2026-11-28"), kind: .passed, thing: "t1", answer: .applied)])
}

@Test func turningTheSwitchOffAfterItFiredStillCountsTheDay() throws {
    var s = opened(OffloadState(things: [dentist, plain("t2", "Kargoyu gönder", "2026-11-28", "15:00")]), at: noon)
    #expect(s.ask?.thing == "t1")
    _ = s.handle(.asking(false), at: evening)
    _ = s.handle(.asking(true), at: evening)
    _ = s.handle(.appeared, at: date("2026-11-29", "09:00"))
    #expect(s.snapshot.asks?.sent.map(\.thing) == ["t1"] && s.snapshot.asks?.quiet.isEmpty == true)
}

// MARK: - Geri al: until midnight, or his next change

@Test func geriAlIsOfferedUntilMidnightAndTheLineForOneMoreOpen() throws {
    let s = opened(OffloadState(things: [dentist]), at: noon)
    let (t, _) = try answered(s, try #require(s.ask).id, .tomorrow, at: evening)
    // Opened the same evening and left open past midnight: the undo is gone with the day.
    var a = t
    _ = a.handle(.appeared, at: date("2026-11-28", "23:50"))
    #expect(a.canUndoAsk)
    let moved = a.state
    #expect(a.handle(.undo, at: date("2026-11-29", "00:00").addingTimeInterval(30)).isEmpty && a.state == moved)
    #expect(!a.canUndoAsk && !a.canUndo)
    _ = a.handle(.appeared, at: date("2026-11-29", "00:10"))
    #expect(a.askNotice == nil, "shown yesterday: not again")
    // First opened the next morning: the line says what happened, once, without "Geri al".
    var b = Session(try decoded(t.snapshot))
    _ = b.handle(.appeared, at: date("2026-11-29", "09:00"))
    #expect(b.askNotice?.result == .moved && !b.canUndoAsk && !b.canUndo)
    #expect(b.handle(.undo, at: date("2026-11-29", "09:01")).isEmpty && b.state == moved)
    _ = b.handle(.appeared, at: date("2026-11-29", "18:00"))
    #expect(b.askNotice != nil, "the same day it stays")
    _ = b.handle(.appeared, at: date("2026-11-30", "09:00"))
    #expect(b.askNotice == nil)
}

@Test func hisNextChangeEndsTheLineAndItsUndo() throws {
    let state = OffloadState(things: [dentist, Thing(id: "d2", title: "Duş", pickedFor: day("2026-11-28"))])
    let s = opened(state, at: noon)
    var (t, _) = try answered(s, try #require(s.ask).id, .close, at: evening)
    _ = t.handle(.appeared, at: date("2026-11-28", "21:00"))
    #expect(t.canUndoAsk)
    // Opening again, or an event that changes nothing, keeps it.
    _ = t.handle(.appeared, at: date("2026-11-28", "21:05"))
    _ = t.handle(.startListening(voice: false), at: date("2026-11-28", "21:05"))
    _ = t.handle(.cancel, at: date("2026-11-28", "21:05"))
    #expect(t.askNotice != nil)
    _ = t.handle(.choose("d2", .close("d2")), at: date("2026-11-28", "21:06"))
    #expect(t.askNotice == nil && !t.canUndoAsk && t.canUndo)
    _ = t.handle(.undo, at: date("2026-11-28", "21:07"))
    #expect(t.state["d2"]?.state == .open && t.state["t1"]?.state == .done, "the undo is his own tap's, not the notification's")
    #expect(try decoded(t.snapshot).asks?.notice == nil)
}

// MARK: - Tomorrow does not fit, through the Session

@Test func ertesiGuneAlAppliesTheOffersMoveAndTheOfferStaysAway() throws {
    let state = fullTomorrow()
    let s = opened(state, at: noon)
    let a = try #require(s.ask)
    #expect(a.kind == .full)
    var (t, effects) = try answered(s, a.id, .move, at: evening)
    #expect(effects == [.persist] && t.state["n6"]?.schedule == .day(day("2026-11-30"), part: nil))
    _ = t.handle(.appeared, at: date("2026-11-28", "22:30"))
    #expect(t.phase == .idle, "the opening offer about that day does not come after his answer")
    #expect(t.askNotice?.result == .moved && t.askNotice?.title == "Kargo" && t.canUndoAsk)
    _ = t.handle(.undo, at: date("2026-11-28", "22:31"))
    #expect(t.state == state)
}

@Test func kalsinChangesNothingLeavesNoLineAndCountsAsTheDaysAnswer() throws {
    let state = fullTomorrow()
    let s = opened(state, at: noon)
    let a = try #require(s.ask)
    var (t, effects) = try answered(s, a.id, .leave, at: evening)
    #expect(effects == [.persist] && t.state == state)
    #expect(t.snapshot.asks?.quiet == ["full": 1] && t.snapshot.asks?.sent.first?.answer == .declined)
    _ = t.handle(.appeared, at: date("2026-11-28", "22:30"))
    #expect(t.phase == .idle && t.askNotice == nil && !t.canUndo)
    _ = t.handle(.appeared, at: date("2026-11-29", "09:00"))
    #expect(t.phase == .idle, "nor the next morning, when that day is today")
    // Without an answer the full day meets him as the opening offer, as before.
    var u = s
    _ = u.handle(.appeared, at: date("2026-11-28", "22:30"))
    guard case .proposal(let p) = u.phase else { Issue.record("\(u.phase)"); return }
    #expect(p.source == .offer(.dayDoesNotFit(moving: "Kargo")))
    #expect(u.snapshot.asks?.sent == [.init(day: day("2026-11-28"), kind: .full, thing: "n6")] && u.askNotice == nil)
}

@Test func aQuestionAboutADayThatPassedIsStale() throws {
    let s = opened(fullTomorrow(), at: noon)
    let a = try #require(s.ask)
    let (sunday, _) = try answered(s, a.id, .move, at: date("2026-11-29", "10:00"))
    #expect(sunday.state["n6"]?.schedule == a.to, "on the full day itself the move still stands")
    var (monday, _) = try answered(s, a.id, .move, at: date("2026-11-30", "10:00"))
    #expect(monday.state["n6"]?.schedule == a.from)
    _ = monday.handle(.appeared, at: date("2026-11-30", "10:01"))
    #expect(monday.askNotice?.result == .stale && monday.askNotice?.title == "Kargo")
}

// MARK: - Storage

@Test func theRecordIsStoredErasedAndLeftOutOfTheExport() throws {
    // A file from before asks loads with the switch off.
    let old = try JSONDecoder.offload.decode(Snapshot.self, from: try Data(contentsOf: fixtures.appendingPathComponent("snapshot_pre_agent.json")))
    #expect(old.asks == nil && !Session(old).asking)
    #expect(!String(decoding: try JSONEncoder.offload.encode(Session(old).snapshot), as: UTF8.self).contains("asks"), "and is written back without it")
    // The pending ask, a line to show and the counts survive the store.
    let s = opened(OffloadState(things: [dentist, plain("t2", "Kargoyu gönder", "2026-11-28", "15:00")]), at: noon)
    var (t, _) = try answered(s, try #require(s.ask).id, .close, at: evening)
    _ = t.handle(.remindedLater("t2"), at: evening)
    let store = SnapshotStore(url: FileManager.default.temporaryDirectory.appendingPathComponent("offload-asks-\(UUID().uuidString)/snapshot.json"))
    try store.save(t.snapshot)
    guard case .loaded(let back) = store.load() else { Issue.record("not loaded"); return }
    #expect(back == t.snapshot && back.asks?.notice?.result == .closed && back.asks?.snoozed.count == 1)
    try store.save(s.snapshot)
    guard case .loaded(let pending) = store.load() else { Issue.record("not loaded"); return }
    #expect(pending.asks?.pending == s.ask)
    try store.erase()
    // A record a later build wrote in another shape falls back to "off"; his things survive.
    guard case .object(var o)? = JSONValue.parse(try JSONEncoder.offload.encode(t.snapshot)) else { Issue.record("not an object"); return }
    o["asks"] = .object(["on": .string("yes")])
    let odd = try JSONDecoder.offload.decode(Snapshot.self, from: try JSONEncoder.offload.encode(JSONValue.object(o)))
    #expect(odd.asks == nil && odd.state == t.state)
    // The export holds his things and words, nothing of this.
    #expect(!String(decoding: try t.snapshot.exportData(), as: UTF8.self).contains("asks"))
    // "Bütün verileri sil" resets it: switch off, nothing pending, nothing counted.
    #expect(t.handle(.eraseAll, at: evening) == [.erase])
    #expect(!t.asking && t.ask == nil && t.askNotice == nil && t.snapshot.asks == nil)
}

// MARK: - Seven days

private let deny = ["gecik", "kaçır", "overdue", "late", "missed", "streak", "ignored", "unanswered"]

/// A week with asks on (Mon 30 Nov to Sun 6 Dec 2026), through the real Session, with a save to disk every
/// day and a cold load before every launch, the background launches for a button included.
///
/// | Day | What happens |
/// |-----|--------------|
/// | Mon | 08:40 opens. "Dişçiyi ara" is at 11:00; its ask fires at 20:30 and he does not answer. |
/// | Tue | 09:00 opens: Monday's ask left nothing to see. "Kargoyu gönder" 10:00 is asked at 20:30; 20:40 "Yarına al" from the lock screen. |
/// | Wed | Never opened: nothing is asked, though "Bankayı ara" 14:00 passes. |
/// | Thu | 08:00 opens: one line about Tuesday's move, without "Geri al". Nothing qualifies today. |
/// | Fri | 09:00 opens; "Ödevi yükle" 13:00 is planned for the evening; 13:05 he closes it himself: the ask is withdrawn. |
/// | Sat | 10:00 opens: Sunday does not fit, the ask is planned; 20:45 "Kalsın". 22:30 opens: no offer about Sunday. |
/// | Sun | 10:00 opens: no offer, no ask (three in seven days). |
@Test func aWeekWithAsksHoldsEveryDay() throws {
    let sunday = day("2026-12-06")
    let adds: [Action] = [
        .add(NewThing(title: "Dişçiyi ara", when: .time(day("2026-11-30"), time("11:00")))),
        .add(NewThing(title: "Kargoyu gönder", when: .time(day("2026-12-01"), time("10:00")))),
        .add(NewThing(title: "Bankayı ara", when: .time(day("2026-12-02"), time("14:00")))),
        .add(NewThing(title: "Ödevi yükle", when: .time(day("2026-12-04"), time("13:00")))),
        .add(NewThing(title: "Prova", kind: .fixed, when: .time(sunday, time("08:30")), minutes: 840)),
    ] + ["Duş", "Masa", "Çamaşır", "Market", "Fidan"].map { .add(NewThing(title: $0, when: .day(sunday, part: nil))) }
    let first = Reducer.reduce(OffloadState(), adds.map { Op($0) }, now: now("2026-11-30", "08:00"))
    #expect(first.rejected.isEmpty)
    let store = SnapshotStore(url: FileManager.default.temporaryDirectory.appendingPathComponent("offload-askweek-\(UUID().uuidString)/snapshot.json"))
    try store.save(Snapshot(state: first.state))
    var fired: [(day: Day, thing: ThingID)] = []

    /// A cold launch: the file, then the reminder settings.
    func launch(_ d: String, _ t: String) throws -> Session {
        guard case .loaded(let snap) = store.load() else { throw CocoaError(.fileReadCorruptFile) }
        var s = Session(snap)
        _ = s.handle(.reminders(.init()), at: date(d, t))
        return s
    }
    func open(_ d: String, _ t: String) throws -> Session {
        var s = try launch(d, t)
        _ = s.handle(.appeared, at: date(d, t))
        if case .proposal = s.phase, !(d == "2026-12-05" || d == "2026-12-06") { _ = s.handle(.dismiss, at: date(d, t)) }
        try store.save(s.snapshot)
        return s
    }
    /// What holds at the end of every day.
    func check(_ label: String, _ s: Session) throws {
        #expect(s.state.things.count == 10, "\(label): nothing he said is lost, nothing appeared")
        let h = s.snapshot.asks ?? AskHistory()
        #expect(Dictionary(grouping: h.sent, by: \.day).values.allSatisfy { $0.count == 1 }, "\(label): two on a day")
        for k in 0..<7 {
            let end = day("2026-11-30").adding(days: k)
            #expect(h.sent.filter { $0.day > end.adding(days: -7) && $0.day <= end }.count <= AskPlan.perWeek, "\(label): four in seven days")
        }
        #expect(Set(h.sent.map(\.thing)).count == h.sent.count, "\(label): a thing asked about twice")
        if let p = h.pending { #expect(!h.sent.contains { $0.thing == p.thing }, "\(label): asking again") }
        #expect(h.sent.map(\.day) == fired.map(\.day) && h.sent.map(\.thing) == fired.map(\.thing), "\(label): \(h.sent)")
        let stored = String(decoding: try JSONEncoder.offload.encode(h), as: UTF8.self).lowercased()
        #expect(deny.filter { stored.contains($0) }.isEmpty, "\(label): the stored record says \(deny.filter { stored.contains($0) })")
    }
    func id(_ title: String, _ s: Session) -> ThingID { s.state.things.first { $0.title == title }!.id }

    // Monday.
    var s = try open("2026-11-30", "08:40")
    #expect(s.ask == nil, "off until he turns it on")
    _ = s.handle(.asking(true), at: date("2026-11-30", "08:41"))
    try store.save(s.snapshot)
    let monday = try #require(s.ask)
    #expect(monday.kind == .passed && monday.thing == id("Dişçiyi ara", s) && monday.fireDate == date("2026-11-30", "20:30"))
    fired.append((monday.day, monday.thing))   // it fires at 20:30; he does not answer
    // Tuesday.
    s = try open("2026-12-01", "09:00")
    #expect(s.askNotice == nil && !s.canUndo && s.line == nil, "Monday's ask left nothing to see")
    #expect(s.state[monday.thing]?.when == .time(day("2026-11-30"), time("11:00")) && s.state[monday.thing]?.state == .open)
    let tuesday = try #require(s.ask)
    #expect(tuesday.thing == id("Kargoyu gönder", s) && tuesday.day == day("2026-12-01"))
    fired.append((tuesday.day, tuesday.thing))
    s = try launch("2026-12-01", "20:40")   // the lock screen: a background launch, no open
    #expect(s.handle(.askAnswered(id: tuesday.id, .tomorrow), at: date("2026-12-01", "20:40")) == [.persist])
    try store.save(s.snapshot)
    #expect(s.state[tuesday.thing]?.when == .time(day("2026-12-02"), time("10:00")) && s.ask == nil)
    try check("Tue", s)
    // Wednesday: never opened. The file is as Tuesday left it: nothing pending, so nothing fires.
    s = try launch("2026-12-02", "21:00")
    #expect(s.ask == nil)
    try check("Wed", s)
    // Thursday.
    s = try open("2026-12-03", "08:00")
    #expect(s.askNotice?.result == .moved && s.askNotice?.title == "Kargoyu gönder" && !s.canUndoAsk && !s.canUndo)
    #expect(s.ask == nil, "Wednesday's hours passed on another day; nothing has an hour today")
    try check("Thu", s)
    // Friday.
    s = try open("2026-12-04", "09:00")
    #expect(s.askNotice == nil, "the line was shown yesterday")
    let homework = id("Ödevi yükle", s)
    #expect(s.ask?.thing == homework)
    #expect(s.handle(.choose(homework, .close(homework)), at: date("2026-12-04", "13:05")) == [.persist])
    #expect(s.ask == nil, "he did it himself: withdrawn before it fired")
    try store.save(s.snapshot)
    try check("Fri", s)
    // Saturday.
    s = try open("2026-12-05", "10:00")
    let saturdayAsk = try #require(s.ask)
    #expect(saturdayAsk.kind == .full && saturdayAsk.line == .tomorrowDoesNotFit(moving: "Fidan") && saturdayAsk.fireDate == date("2026-12-05", "20:30"))
    fired.append((saturdayAsk.day, saturdayAsk.thing))
    s = try launch("2026-12-05", "20:45")
    let beforeAnswer = s.state
    #expect(s.handle(.askAnswered(id: saturdayAsk.id, .leave), at: date("2026-12-05", "20:45")) == [.persist])
    try store.save(s.snapshot)
    #expect(s.state == beforeAnswer)
    s = try open("2026-12-05", "22:30")
    #expect(s.phase == .idle && s.askNotice == nil, "he said Kalsın: no offer about Sunday, no line")
    try check("Sat", s)
    // Sunday.
    s = try open("2026-12-06", "10:00")
    #expect(s.phase == .idle && s.ask == nil && s.askNotice == nil)
    try check("Sun", s)
    #expect(s.snapshot.asks?.sent.map(\.answer) == [nil, .applied, .declined])
    #expect(s.snapshot.asks?.quiet == ["full": 1], "Tuesday's answer ended the first kind's quiet run")
    try store.erase()
}
