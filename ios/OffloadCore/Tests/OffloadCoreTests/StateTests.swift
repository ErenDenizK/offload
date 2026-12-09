import Foundation
import Testing
@testable import OffloadCore

// MARK: - Idempotency (an offline queue may send the same answer twice)

private let batch = [Op(.add(NewThing(title: "Süt al"))), Op(.add(NewThing(title: "Proje", deadline: Deadline(day: day("2026-12-04")), hours: 10))),
                     Op(.say("İkisini tuttum."))]

@Test func replayingTheSameUtteranceChangesNothing() {
    let first = Reducer.reduce(OffloadState(), batch, now: saturday, utterance: "held-1")
    #expect(first.applied.count == 2 && !first.replayed)
    let second = Reducer.reduce(first.state, batch, now: saturday, utterance: "held-1")
    #expect(second.replayed)
    #expect(second.state == first.state)
    #expect(second.applied.isEmpty && second.say == nil)
    // Even later, after the clock moved.
    #expect(Reducer.reduce(first.state, batch, now: now("2026-11-29", "08:00"), utterance: "held-1").state == first.state)
    // Another utterance with the same words is applied.
    #expect(Reducer.reduce(first.state, batch, now: saturday, utterance: "held-2").state.things.count == 4)
}

@Test func undoForgetsTheUtteranceSoTheStateIsExactlyAsBefore() {
    let s = OffloadState()
    let out = Reducer.reduce(s, batch, now: saturday, utterance: "held-1")
    #expect(Reducer.undo(out) == s)
    #expect(Reducer.undo(out, in: out.state) == s)
}

@Test func appliedUtterancesSurviveStorage() throws {
    let s = Reducer.reduce(OffloadState(), batch, now: saturday, utterance: "held-7").state
    let back = try JSONDecoder().decode(OffloadState.self, from: try JSONEncoder().encode(s))
    #expect(back == s)
    #expect(Reducer.reduce(back, batch, now: saturday, utterance: "held-7").replayed)
}

// MARK: - Versioning

@Test func storedStateCarriesItsVersion() throws {
    let data = try JSONEncoder().encode(OffloadState())
    guard case .object(let o)? = JSONValue.parse(data) else { Issue.record(); return }
    #expect(o["version"] == .number(Double(OffloadState.currentVersion)))
}

@Test func stateWrittenBeforeTheVersionFieldStillLoads() throws {
    let old = #"{"things":[{"id":"t1","title":"Duş","area":"home","kind":"thing","state":"open","when":{"none":{}}}],"nextNumber":4}"#
    let s = try JSONDecoder().decode(OffloadState.self, from: Data(old.utf8))
    #expect(s.things.map(\.title) == ["Duş"])
    #expect(s.nextNumber == 4)
    #expect(s.appliedUtterances.isEmpty)
}

/// `remindMinutes` (decision log §74) came after version 2 without a version bump: a file without it loads
/// with the default, a file with it round-trips, and a value that cannot be read falls back to the default
/// while the thing and everything else on it survive.
@Test func aThingsReminderChoiceIsOptionalAndLenient() throws {
    let old = #"{"version":2,"things":[{"id":"t1","title":"Duş","area":"home","kind":"thing","state":"open","when":{"none":{}}}],"nextNumber":2}"#
    let s = try JSONDecoder().decode(OffloadState.self, from: Data(old.utf8))
    #expect(s.things.map(\.title) == ["Duş"] && s.things[0].remindMinutes == nil)

    var newer = s
    newer.things.append(Thing(id: "t2", title: "Kahve", kind: .fixed, when: .time(day("2026-11-28"), time("19:00")), remindMinutes: 0))
    newer.things.append(Thing(id: "t3", title: "Ders", kind: .fixed, when: .weekly(.tue, time("10:00")), remindMinutes: -1))
    newer.things[0].remindMinutes = 45
    let data = try JSONEncoder().encode(newer)
    #expect(try JSONDecoder().decode(OffloadState.self, from: data) == newer)
    // Unset is not written, so a file from before stays byte-for-byte what it was.
    #expect(!String(decoding: try JSONEncoder().encode(s), as: UTF8.self).contains("remindMinutes"))

    let odd = old.replacingOccurrences(of: #""state":"open","#, with: #""state":"open","remindMinutes":"yarım saat","note":"x","#)
    let back = try JSONDecoder().decode(OffloadState.self, from: Data(odd.utf8))
    #expect(back.things.count == 1 && back.things[0].remindMinutes == nil && back.things[0].note == "x")
}

@Test func aNewerVersionIsRefusedNotGuessed() {
    let newer = #"{"version":3,"things":[],"nextNumber":1}"#
    #expect(throws: StateDecodingError.newerVersion(3)) { try JSONDecoder().decode(OffloadState.self, from: Data(newer.utf8)) }
}

@Test func migrationHook() throws {
    let raw = json(#"{"things":[],"nextNumber":3}"#)
    #expect(try OffloadState.migrate(raw, from: OffloadState.currentVersion) == raw)  // current → current is the identity
    // A future step runs on the raw JSON; a missing step is an error, never a silent pass.
    let rename: OffloadState.Migration = { v in
        guard case .object(var o) = v else { return v }
        o["nextNumber"] = o["counter"]
        o["counter"] = nil
        return .object(o)
    }
    let v1 = json(#"{"things":[],"counter":9}"#)
    #expect(try OffloadState.migrate(v1, from: 1, to: 2, steps: [1: rename]) == json(#"{"things":[],"nextNumber":9}"#))
    #expect(throws: StateDecodingError.noMigration(from: 1)) { try OffloadState.migrate(v1, from: 1, to: 2, steps: [:]) }
}

@Test func versionOneLoadsAndItsBareDaysBecomePickedDays() throws {
    // v1 had no `pickedFor`: a thing's bare day was its chosen day. Nothing else changes; nothing else is picked.
    let v1 = #"""
    {"version":1,"nextNumber":5,"things":[
     {"id":"t1","title":"Duş","area":"home","kind":"thing","state":"open","when":{"day":{"_0":"2026-11-27"}}},
     {"id":"t2","title":"Masa","area":"home","kind":"thing","state":"open","when":{"day":{"_0":"2026-11-28","part":"evening"}}},
     {"id":"t3","title":"Staj maili","area":"work","kind":"thing","state":"open","when":{"none":{}},"deadline":{"day":"2026-11-30"}},
     {"id":"t4","title":"Ders","area":"school","kind":"fixed","state":"open","when":{"time":{"_0":"2026-11-28","_1":"10:00"}}}]}
    """#
    let s = try JSONDecoder().decode(OffloadState.self, from: Data(v1.utf8))
    #expect(s["t1"]!.pickedFor == day("2026-11-27") && s["t1"]!.when == .none)
    #expect(s["t2"]!.pickedFor == nil && s["t2"]!.when == .day(day("2026-11-28"), part: .evening))
    #expect(s.things.dropFirst().allSatisfy { $0.pickedFor == nil })
    #expect(s["t3"]!.deadline == Deadline(day: day("2026-11-30")) && s["t4"]!.when == .time(day("2026-11-28"), time("10:00")))
    // A picked day that passed is in today as a fact.
    #expect(DayView.things(s, on: saturday.day, today: saturday.day).map(\.id) == ["t1", "t2"])
    let back = try JSONDecoder().decode(OffloadState.self, from: try JSONEncoder().encode(s))
    #expect(back == s)
}

// MARK: - Clock edges

@Test(arguments: [("21:59", "2026-11-28", false), ("22:00", "2026-11-29", true), ("23:59", "2026-11-29", true),
                  ("00:00", "2026-11-28", true), ("03:59", "2026-11-28", true), ("04:00", "2026-11-28", false)])
func headerNightWindow(_ t: String, _ expected: String, _ tomorrow: Bool) {
    let h = DayView.headerDay(now("2026-11-28", t))
    #expect(h.day == day(expected))
    #expect(h.isTomorrow == tomorrow)
}

private func utc(_ s: String) -> Date { ISO8601DateFormatter().date(from: s)! }

@Test func istanbulAroundMidnightAllYear() {
    // Istanbul is UTC+3 all year (no DST since 2016).
    #expect(Now(utc("2026-11-28T20:59:00Z")) == now("2026-11-28", "23:59"))
    #expect(Now(utc("2026-11-28T21:00:00Z")) == now("2026-11-29", "00:00"))
    #expect(Now(utc("2026-07-01T21:00:00Z")) == now("2026-07-02", "00:00"))
    #expect(Now(utc("2026-12-31T21:00:00Z")) == now("2027-01-01", "00:00"))
}

@Test func aZoneWithDaylightSavingKeepsTheWallClockAndTheDays() {
    var berlin = Calendar(identifier: .gregorian)
    berlin.timeZone = TimeZone(identifier: "Europe/Berlin")!
    // Spring forward on 2026-03-29: 02:00 does not exist.
    #expect(Now(utc("2026-03-29T00:59:00Z"), calendar: berlin) == now("2026-03-29", "01:59"))
    #expect(Now(utc("2026-03-29T01:00:00Z"), calendar: berlin) == now("2026-03-29", "03:00"))
    // Fall back on 2026-10-25: 02:30 happens twice, the day stays the same.
    #expect(Now(utc("2026-10-25T00:30:00Z"), calendar: berlin) == now("2026-10-25", "02:30"))
    #expect(Now(utc("2026-10-25T01:30:00Z"), calendar: berlin) == now("2026-10-25", "02:30"))
    // Day arithmetic is civil, so a 23- or 25-hour day is still one day.
    #expect(TurkishDates.resolve("yarın", now: Now(utc("2026-03-28T22:59:00Z"), calendar: berlin))?.candidates == [Moment(day("2026-03-29"))])
    #expect(TurkishDates.resolve("yarın", now: Now(utc("2026-03-29T01:30:00Z"), calendar: berlin))?.candidates == [Moment(day("2026-03-30"))])
    #expect(TurkishDates.resolve("öbür gün", now: Now(utc("2026-10-24T22:30:00Z"), calendar: berlin))?.candidates == [Moment(day("2026-10-27"))])
}

@Test(arguments: [
    ("yarın", "2026-11-30", "2026-12-01"), ("yarın", "2026-12-31", "2027-01-01"), ("yarın", "2028-02-28", "2028-02-29"),
    ("yarın", "2028-02-29", "2028-03-01"), ("yarın", "2027-02-28", "2027-03-01"), ("ayın 31'i", "2026-11-15", "2026-12-31"),
    ("ayın 29'u", "2027-02-10", "2027-03-29"), ("ayın 29'u", "2028-02-10", "2028-02-29"), ("pazartesi", "2026-11-29", "2026-11-30"),
    ("pazar", "2026-11-30", "2026-12-06"), ("cumartesi", "2026-11-29", "2026-12-05"), ("hafta sonu", "2026-11-29", "2026-11-29"),
    ("31 aralık", "2026-12-31", "2026-12-31"), ("1 ocak", "2026-12-31", "2027-01-01"), ("in 3 days", "2026-12-30", "2027-01-02"),
])
func monthYearAndWeekEdges(_ text: String, _ today: String, _ expected: String) {
    #expect(TableDateResolver(.mixed).resolve(text, now: now(today, "12:00"))?.candidates == [Moment(day(expected))])
}

@Test func haftayaOnASundayIsTheNextCalendarWeek() {
    // Weeks start on Monday: on a Sunday, next week's Monday is the next day.
    #expect(TurkishDates.resolve("haftaya pazartesi", now: now("2026-11-29", "12:00"))?.candidates.map(\.day) == [day("2026-11-30")])
    #expect(TurkishDates.resolve("gelecek pazartesi", now: now("2026-11-29", "12:00"))?.candidates.map(\.day)
        == [day("2026-11-30"), day("2026-12-07")])
}

@Test func timesAroundMidnight() {
    #expect(TurkishDates.resolve("yarın", now: now("2026-11-28", "23:55"))?.candidates == [Moment(day("2026-11-29"))])
    #expect(TurkishDates.resolve("bugün", now: now("2026-11-29", "00:05"))?.candidates == [Moment(day("2026-11-29"))])
    #expect(TurkishDates.resolve("gece", now: now("2026-11-29", "00:30"))?.candidates == [Moment(day("2026-11-29"), part: .night)])
    #expect(TurkishDates.resolve("akşam", now: now("2026-11-28", "23:00"))?.candidates == [Moment(day("2026-11-29"), part: .evening)])
    #expect(TurkishDates.resolve("23:59", now: now("2026-11-28", "23:59"))?.candidates == [Moment(day("2026-11-29"), time: time("23:59"))])
}

@Test func civilDayMathAgreesWithFoundationOverThreeCenturies() {
    var utcCal = Calendar(identifier: .gregorian)
    utcCal.timeZone = TimeZone(identifier: "UTC")!
    #expect(Day(iso: "2100-02-29") == nil && Day(iso: "2000-02-29") != nil && Day(iso: "1900-02-29") == nil)
    var previous = Day(ordinal: -25568)
    for o in -25567...84_000 {  // 1900 to 2199
        let d = Day(ordinal: o)
        #expect(d.ordinal == o)
        #expect(d.weekday.index == (previous.weekday.index + 1) % 7)
        if o % 211 == 0 {
            let date = Date(timeIntervalSince1970: Double(o) * 86_400)
            let c = utcCal.dateComponents([.year, .month, .day, .weekday], from: date)
            #expect(c.year == d.year && c.month == d.month && c.day == d.day)
            #expect((c.weekday! + 5) % 7 == d.weekday.index)  // Foundation: Sunday = 1
        }
        previous = d
    }
}

@Test func planningNearMidnight() {
    // At 23:30 today has no room left; the share goes to tomorrow, the deadline day.
    let late = Reducer.reduce(OffloadState(), [Op(.add(NewThing(title: "Rapor", deadline: Deadline(day: day("2026-11-29")), hours: 3)))],
                              now: now("2026-11-28", "23:30")).state
    #expect(late.things[0].work!.shares.map(\.day) == [day("2026-11-29")])
    #expect(late.things[0].work!.unplaced(from: day("2026-11-28")) == 0)
    // On the deadline day just after midnight the plan starts today.
    let s = Reducer.settle(late, now: now("2026-11-29", "00:10"))
    #expect(s.things[0].work!.shares.map(\.day) == [day("2026-11-29")])
}
