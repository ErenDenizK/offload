import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

// The app follows the device's time zone (ROUTE E4). Things are stored as a calendar day and a
// wall-clock time with no zone; the zone only decides which instant is "now" and when a reminder
// fires. The app passes the zone in through `Session.calendar` (and the same calendar to
// `ReminderPlan.plan`); with nothing passed, Istanbul stays the default.

private let london = Calendar.offload(in: TimeZone(identifier: "Europe/London")!)
private let newYork = Calendar.offload(in: TimeZone(identifier: "America/New_York")!)

/// An instant at a wall-clock time in `calendar`'s zone.
private func at(_ d: String, _ t: String, in calendar: Calendar) -> Date { calendar.date(day(d), time(t))! }

private let addAdvisor: [JSONValue] = [
    use("add", #"{"title":"Danışman","kind":"fixed","area":"school","day":"2026-12-02","time":"11:00","when_said":"yarın 11'de"}"#),
    use("say", #"{"text":"Danışman yarın 11:00'de."}"#),
]

@Test func withNoZonePassedTheSessionFollowsIstanbul() {
    #expect(Session().calendar.timeZone.identifier == "Europe/Istanbul")
    #expect(ReminderPlan.plan(OffloadState(), now: saturday).isEmpty)
}

@Test func aDeviceInAnotherZoneLivesItsOwnDay() async throws {
    // Tuesday 22:30 in London is already Wednesday 01:30 in Istanbul.
    var rig = Rig(at: at("2026-12-01", "22:30", in: london), script: [addAdvisor])
    rig.session.calendar = london
    let effects = await rig.say("yarın 11'de danışmanla görüşmem var")
    let call = try #require(effects.compactMap { if case .assist(let c) = $0 { return c } else { return nil } }.first)
    #expect(call.now.day == day("2026-12-01"), "today is the device's day")
    let sent = rig.transport.sent(0)
    #expect(sent.contains("TODAY 2026-12-01") && sent.contains("now: Salı 1 Aralık 2026, 22:30") && sent.contains("2026-12-02 Çar 2 Ara (yarın)"),
            "the view, the now line and the date table follow the device")
    let advisor = try #require(rig.thing("Danışman"))
    #expect(advisor.when == .time(day("2026-12-02"), time("11:00")), "\"yarın 11'de\" is Wednesday 11:00 on his clock")
    // The reminder fires 30 minutes before, on his clock.
    let plan = ReminderPlan.plan(rig.session.state, now: Now(rig.clock, calendar: london), calendar: london)
    #expect(plan.map(\.fireDate) == [at("2026-12-02", "10:30", in: london)])
    #expect(plan.first?.fireDate == Date(timeIntervalSince1970: 1_796_207_400), "10:30 UTC (London is UTC+0 in December)")
}

@Test func aZoneChangeBetweenTwoDaysKeepsHisDayAndHour() async throws {
    // Tuesday in Istanbul he says "yarın 11'de"; on Wednesday the phone is in New York.
    var rig = Rig(at: date("2026-12-01", "18:00"), script: [addAdvisor])
    await rig.say("yarın 11'de danışmanla görüşmem var")
    let id = try #require(rig.thing("Danışman")).id
    let istanbulPlan = ReminderPlan.plan(rig.session.state, now: Now(rig.clock))
    #expect(istanbulPlan.map(\.fireDate) == [date("2026-12-02", "10:30")])

    // Saved, flown, opened again: the app passes the new zone in.
    let data = try JSONEncoder.offload.encode(rig.session.snapshot)
    rig.session = Session(try JSONDecoder.offload.decode(Snapshot.self, from: data))
    rig.session.calendar = newYork
    rig.clock = at("2026-12-02", "08:00", in: newYork)
    await rig.send(.appeared)
    let wed = Now(rig.clock, calendar: newYork)
    #expect(wed == now("2026-12-02", "08:00"))
    #expect(rig.session.state[id]?.when == .time(day("2026-12-02"), time("11:00")), "the stored day and hour do not move")
    #expect(DayView.entries(rig.session.state, on: wed.day).map(\.id) == [id], "on today's list in New York")
    let plan = ReminderPlan.plan(rig.session.state, now: wed, calendar: newYork)
    #expect(plan.map(\.fireDate) == [at("2026-12-02", "10:30", in: newYork)], "10:30 on the New York clock")
    #expect(plan.first?.fireDate == Date(timeIntervalSince1970: 1_796_225_400), "15:30 UTC")
    #expect(plan.first?.id == istanbulPlan.first?.id, "the same reminder: its id is the wall-clock day and time")
}

@Test func theUndoWindowEndsAtTheDevicesMidnight() async throws {
    var rig = Rig(at: at("2026-12-01", "23:59", in: london), script: [addAdvisor])
    rig.session.calendar = london
    await rig.say("yarın 11'de danışmanla görüşmem var")
    #expect(rig.session.undoExpiresAt.map { Now($0, calendar: london).day } == day("2026-12-01"))
}

@Test func eraseKeepsTheZoneThatWasPassedIn() {
    var s = Session()
    s.calendar = london
    #expect(s.handle(.eraseAll, at: at("2026-12-01", "10:00", in: london)) == [.erase])
    #expect(s.calendar.timeZone.identifier == "Europe/London", "a fresh start is still on his clock")
}

@Test func theTraceReportCountsDaysOnTheDevicesClock() {
    var s = Session()
    s.calendar = london
    _ = s.handle(.startListening(voice: false), at: at("2026-12-01", "22:30", in: london))
    _ = s.handle(.finish("selam"), at: at("2026-12-01", "22:30", in: london))
    #expect(s.traceReport.days.map(\.day) == ["2026-12-01"])
}
