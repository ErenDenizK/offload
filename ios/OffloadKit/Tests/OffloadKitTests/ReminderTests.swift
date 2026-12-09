import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

// Reminders (decision log §74, docs/research/reminders_proposal_2026-12-09.md). Fake things only.

private func fixed(_ id: String, _ title: String, _ d: String, _ t: String) -> Thing {
    Thing(id: ThingID(id), title: title, kind: .fixed, when: .time(day(d), time(t)))
}

private func plain(_ id: String, _ title: String, _ d: String, _ t: String) -> Thing {
    Thing(id: ThingID(id), title: title, when: .time(day(d), time(t)))
}

private func due(_ id: String, _ title: String, _ d: String, _ t: String? = nil) -> Thing {
    Thing(id: ThingID(id), title: title, deadline: Deadline(day: day(d), time: t.map(time)))
}

private func plan(_ things: [Thing], _ n: Now = saturday, settings: ReminderSettings = .init(), day: DaySettings = .init()) -> [PlannedReminder] {
    ReminderPlan.plan(OffloadState(things: things), now: n, settings: settings, day: day)
}

// MARK: - What gets one, and when

@Test func aFixedEntryIsRemindedThirtyMinutesBefore() throws {
    let r = plan([fixed("f1", "Kahve buluşması", "2026-11-28", "19:00")])
    #expect(r.count == 1)
    let x = try #require(r.first)
    #expect(x.kind == .before && x.day == day("2026-11-28") && x.time == time("18:30") && x.things == ["f1"])
    #expect(x.line == .before(time: time("19:00"), title: "Kahve buluşması", minutes: 30))
    #expect(x.fireDate == date("2026-11-28", "18:30"))
    #expect(!x.passive && !x.closable)
    #expect(x.id.hasPrefix("t-f1-2026-11-28-1830-"))
}

@Test(arguments: [(15, "18:45"), (30, "18:30"), (60, "18:00")])
func theDefaultLeadIsTheSettingsChoice(_ lead: Int, _ at: String) {
    let r = plan([fixed("f1", "Kahve buluşması", "2026-11-28", "19:00")], settings: ReminderSettings(leadMinutes: lead))
    #expect(r.map(\.time) == [time(at)])
    #expect(r.first?.line == .before(time: time("19:00"), title: "Kahve buluşması", minutes: lead))
}

@Test func aPlainThingWithAnHourIsRemindedAtTheHour() throws {
    let r = plan([plain("t1", "Dişçiyi ara", "2026-11-29", "11:00")])
    let x = try #require(r.first)
    #expect(r.count == 1 && x.kind == .atHour && x.day == day("2026-11-29") && x.time == time("11:00"))
    #expect(x.line == .now(title: "Dişçiyi ara") && x.closable && !x.passive)
    #expect(x.id.hasPrefix("t-t1-2026-11-29-1100-"))
}

@Test func aLeadCanCrossMidnight() {
    let r = plan([fixed("f1", "Gece treni", "2026-11-29", "00:15")])
    #expect(r.map(\.day) == [day("2026-11-28")] && r.map(\.time) == [time("23:45")])
}

@Test func nothingForThingsWithoutAClockTimeOrNotOpen() {
    var closed = plain("c1", "Kapanan", "2026-11-29", "10:00")
    closed.state = .done
    var dropped = fixed("c2", "Bırakılan", "2026-11-29", "12:00")
    dropped.state = .dropped
    let things = [
        Thing(id: "d1", title: "Bir gün", pickedFor: day("2026-11-29")),
        Thing(id: "d2", title: "Akşam", when: .day(day("2026-11-29"), part: .evening)),
        Thing(id: "d3", title: "Bekleyen"),
        Thing(id: "w1", title: "Ders", kind: .fixed, when: .weekly(.sun, time("10:00"))),
        Thing(id: "k1", title: "Proje", work: Work(unit: .hours, total: 4)),
        closed, dropped,
        plain("p1", "Geçti", "2026-11-28", "09:00"),
        fixed("p2", "Az sonra", "2026-11-28", "12:50"),  // its 12:20 reminder time passed already
    ]
    #expect(plan(things).isEmpty)
}

@Test func switchedOffPlansNothing() {
    let things = [fixed("f1", "Kahve buluşması", "2026-11-28", "19:00"), due("d1", "Rapor", "2026-11-29")]
    #expect(plan(things, settings: ReminderSettings(enabled: false)).isEmpty)
    #expect(!plan(things).isEmpty)
}

@Test func theHorizonIsSevenDays() {
    let r = plan([plain("a", "Bir", "2026-12-04", "10:00"), plain("b", "İki", "2026-12-05", "10:00")])
    #expect(r.map(\.things) == [["a"]])
}

// MARK: - His own choice for one thing (remindMinutes)

private func with(_ t: Thing, remind: Int?) -> Thing {
    var t = t
    t.remindMinutes = remind
    return t
}

@Test func overrideZeroIsAtTheHour() throws {
    let x = try #require(plan([with(fixed("f1", "Kahve buluşması", "2026-11-28", "19:00"), remind: 0)]).first)
    #expect(x.kind == .atHour && x.time == time("19:00") && x.line == .now(title: "Kahve buluşması"))
    #expect(!x.closable, "a fixed entry is not closed by a button")
}

@Test func overrideMinusOneIsNever() {
    #expect(plan([with(fixed("f1", "Kahve buluşması", "2026-11-28", "19:00"), remind: -1),
                  with(plain("t1", "Dişçiyi ara", "2026-11-29", "11:00"), remind: -1)]).isEmpty)
    // Never also keeps a deadline out of the morning line.
    let early = now("2026-11-28", "07:30")
    #expect(plan([with(due("d1", "Rapor", "2026-11-28"), remind: -1), due("d2", "Form", "2026-11-29")], early).first?.things == ["d2"])
}

@Test func overrideMinutesBeforeWorksForAPlainThingToo() {
    let r = plan([with(plain("t1", "Dişçiyi ara", "2026-11-29", "11:00"), remind: 45), with(fixed("f1", "Kahve buluşması", "2026-11-28", "19:00"), remind: 60)],
                 settings: ReminderSettings(leadMinutes: 15))
    #expect(r.map(\.line) == [.before(time: time("19:00"), title: "Kahve buluşması", minutes: 60), .before(time: time("11:00"), title: "Dişçiyi ara", minutes: 45)])
    #expect(r.map(\.time) == [time("18:00"), time("10:15")] && r.allSatisfy { $0.kind == .before && !$0.closable })
}

@Test func aWeeklyEntryIsRemindedOnlyWhenHeAskedForIt() {
    let weekly = Thing(id: "w1", title: "Ders", kind: .fixed, when: .weekly(.tue, time("10:00")))
    #expect(plan([weekly]).isEmpty)
    #expect(plan([with(weekly, remind: -1)]).isEmpty)
    let r = plan([with(weekly, remind: 30)], settings: ReminderSettings(leadMinutes: 60))
    #expect(r.map(\.day) == [day("2026-12-01")] && r.map(\.time) == [time("09:30")])
    #expect(r.first?.line == .before(time: time("10:00"), title: "Ders", minutes: 30))
    #expect(plan([with(weekly, remind: 0)], now("2026-11-24", "08:00")).map(\.day) == [day("2026-11-24")], "the next tuesday is past the horizon")
}

// MARK: - The morning line

@Test func theMorningLineHoldsOpenDeadlinesDueTodayOrTomorrowNearestFirstAtMostTwo() throws {
    let early = now("2026-11-28", "07:30")
    var closed = due("c", "Kapanan form", "2026-11-28")
    closed.state = .done
    let things = [
        due("d3", "Burs formu", "2026-11-29"),
        due("d1", "Lab raporu", "2026-11-28", "23:59"),
        due("d2", "Kira", "2026-11-29", "12:00"),
        due("d4", "Sonraki", "2026-11-30"),
        closed,
    ]
    let mornings = plan(things, early).filter { $0.kind == .morning }
    let first = try #require(mornings.first)
    #expect(first.day == day("2026-11-28") && first.time == time("09:00") && first.passive && !first.closable)
    #expect(first.line == .morning([.init(title: "Lab raporu", tomorrow: false, time: time("23:59")),
                                    .init(title: "Kira", tomorrow: true, time: time("12:00"))]))
    #expect(first.things == ["d1", "d2"])
    #expect(first.id.hasPrefix("m-2026-11-28-"))
    // The next morning: due that day and the day after.
    #expect(mornings.dropFirst().first?.things == ["d2", "d3"])
    // A day with nothing due today or tomorrow has no morning line.
    #expect(!mornings.contains { $0.day == day("2026-12-01") })
}

@Test func theMorningLineFollowsTheDayStartAndSkipsWhatPassed() {
    let things = [due("d1", "Lab raporu", "2026-11-28", "08:30"), due("d2", "Burs formu", "2026-11-28")]
    let day7 = DaySettings(dayStart: time("07:00"))
    let early = now("2026-11-28", "06:00")
    // Day start 07:00: the line is at 08:00 and both are still open then.
    #expect(plan(things, early, day: day7).filter { $0.kind == .morning && $0.day == day("2026-11-28") }.map(\.time) == [time("08:00")])
    #expect(plan(things, early, day: day7).first?.things == ["d1", "d2"])
    // Day start 08:00: at 09:00 the 08:30 deadline has passed, so only the other is named.
    #expect(plan(things, early).first?.things == ["d2"])
    // Once the morning time is behind, that day's line is not planned.
    #expect(plan(things, saturday).filter { $0.day == day("2026-11-28") }.isEmpty)
    // A passed deadline never makes a morning line.
    #expect(plan([due("p", "Geçen", "2026-11-27")], early).isEmpty)
}

// MARK: - Merging and caps

@Test func remindersWithinThirtyMinutesMergeIntoOne() throws {
    let r = plan([fixed("a", "Danışman", "2026-11-28", "14:00"), fixed("b", "Lab", "2026-11-28", "14:30")])
    let x = try #require(r.first)
    #expect(r.count == 1 && x.kind == .merged && x.time == time("13:30") && x.things == ["a", "b"] && !x.closable)
    #expect(x.line == .merged([.init(time: time("14:00"), title: "Danışman"), .init(time: time("14:30"), title: "Lab")]))
    #expect(x.id.hasPrefix("t-a-2026-11-28-1330-"))
    // A fixed entry and a plain thing at its hour merge too.
    #expect(plan([fixed("a", "Danışman", "2026-11-28", "14:30"), plain("b", "Dişçiyi ara", "2026-11-28", "14:10")]).map(\.things) == [["b", "a"]])
    // 31 minutes apart: two reminders.
    #expect(plan([fixed("a", "Danışman", "2026-11-28", "14:00"), fixed("b", "Lab", "2026-11-28", "14:31")]).count == 2)
}

@Test func atMostFourADayEarliestKept() {
    let classes = (0..<6).map { fixed("f\($0)", "Ders \($0)", "2026-11-29", String(format: "%02d:00", 9 + 2 * $0)) }
    let r = plan(classes)
    #expect(r.map(\.things) == [["f0"], ["f1"], ["f2"], ["f3"]])
    // The next day is counted on its own.
    let two = classes + [fixed("g", "Ertesi", "2026-11-30", "10:00")]
    #expect(plan(two).count == 5)
}

@Test func theHardLimitKeepsTheEarliest() {
    let things = (0..<7).flatMap { i in (0..<4).map { k in plain("t\(i)-\(k)", "Şey \(i) \(k)", day("2026-11-29").adding(days: i).iso, String(format: "%02d:00", 9 + 2 * k)) } }
    let all = ReminderPlan.plan(OffloadState(things: things), now: saturday)
    #expect(all.count == 24, "four a day on the six days inside the horizon")
    let few = ReminderPlan.plan(OffloadState(things: things), now: saturday, limit: 5)
    #expect(few == Array(all.prefix(5)))
    #expect(ReminderPlan.limit == 40)
}

// MARK: - Ids

@Test func anUnchangedStateGivesTheSameIds() throws {
    let things = [fixed("f1", "Kahve buluşması", "2026-11-28", "19:00"), plain("t1", "Dişçiyi ara", "2026-11-29", "11:00"), due("d1", "Rapor", "2026-11-29")]
    let a = plan(things), b = plan(things)
    #expect(a == b && Set(a.map(\.id)).count == a.count)
    // Something unrelated changes: the ids stay.
    #expect(plan(things + [Thing(id: "x", title: "Bekleyen")]).map(\.id) == a.map(\.id))
    // A later minute of the same day changes nothing either.
    #expect(plan(things, now("2026-11-28", "12:41")).map(\.id) == a.map(\.id))
    // Changed words get a new id.
    var renamed = things
    renamed[0].title = "Kahve"
    let c = plan(renamed)
    #expect(c[0].id != a[0].id && c[0].id.hasPrefix("t-f1-2026-11-28-1830-") && c.dropFirst().map(\.id) == a.dropFirst().map(\.id))
}

// MARK: - After a save

@Test func closingDroppingOrMovingAThingChangesThePlan() throws {
    let start = Reducer.reduce(OffloadState(), try ops("""
    {"ops":[
     {"op":"add","title":"Dişçiyi ara","day":"2026-11-29","time":"11:00"},
     {"op":"add","title":"Kahve buluşması","kind":"fixed","day":"2026-11-29","time":"19:00"},
     {"op":"add","title":"Rapor","deadline":"2026-11-30"}
    ]}
    """), now: saturday).state
    let before = ReminderPlan.plan(start, now: saturday)
    #expect(before.map(\.things) == [["n3"], ["n1"], ["n2"], ["n3"]], "a morning line, the thing at its hour, the entry, the next morning")
    let closed = ReminderPlan.plan(Reducer.reduce(start, [Op(.close("n1"))], now: saturday).state, now: saturday)
    #expect(closed.map(\.id) == before.filter { $0.things != ["n1"] }.map(\.id))
    let dropped = ReminderPlan.plan(Reducer.reduce(start, [Op(.drop("n2")), Op(.drop("n3"))], now: saturday).state, now: saturday)
    #expect(dropped.map(\.things) == [["n1"]])
    // Moved: the old id is gone and a new one takes its place.
    let moved = ReminderPlan.plan(Reducer.reduce(start, [Op(.move("n2", .time(day("2026-11-30"), time("18:00"))))], now: saturday).state, now: saturday)
    let entry = try #require(moved.first { $0.things == ["n2"] })
    #expect(entry.id.hasPrefix("t-n2-2026-11-30-1730-") && !before.map(\.id).contains(entry.id))
    #expect(moved.filter { $0.things != ["n2"] }.map(\.id) == before.filter { $0.things != ["n2"] }.map(\.id))
}

// MARK: - The calendar

private func instant(_ iso: String) -> Date { ISO8601DateFormatter().date(from: iso)! }

/// Fire instants come from Core's calendar (Europe/Istanbul, no daylight saving since 2016), never from
/// the device's zone: these hold on a machine in UTC as on a phone anywhere, around Europe's clock changes too.
@Test(arguments: [("2026-03-29", "2026-03-29T15:30:00Z"), ("2026-07-15", "2026-07-15T15:30:00Z"),
                  ("2026-10-25", "2026-10-25T15:30:00Z"), ("2026-12-31", "2026-12-31T15:30:00Z")])
func fireInstantsFollowIstanbulAllYear(_ entryDay: String, _ utc: String) {
    let entry = fixed("f1", "Kahve buluşması", entryDay, "19:00")
    let r = ReminderPlan.plan(OffloadState(things: [entry]), now: Now(day: day(entryDay).adding(days: -1), time: time("12:00")))
    #expect(r.map(\.fireDate) == [instant(utc)])
}

/// When the open note of §69 is decided, only the calendar changes: the plan follows the one it is given.
@Test func anotherCalendarGivesThatZonesWallClock() {
    var ny = Calendar(identifier: .gregorian)
    ny.timeZone = TimeZone(identifier: "America/New_York")!
    let things = [fixed("a", "Kahve", "2026-03-07", "19:00"), fixed("b", "Kahve", "2026-03-09", "19:00")]
    let r = ReminderPlan.plan(OffloadState(things: things), now: now("2026-03-06", "12:00"), calendar: ny)
    #expect(r.map(\.fireDate) == [instant("2026-03-07T23:30:00Z"), instant("2026-03-09T22:30:00Z")])
    #expect(r.map(\.time) == [time("18:30"), time("18:30")], "the wall-clock reading is the same; the instant moves with the zone")
}
