import Testing
import Foundation
@testable import OffloadCore

struct DateCase: CustomTestStringConvertible, Sendable {
    let text: String
    let now: Now
    /// Expected candidates as "YYYY-MM-DD[ HH:MM][ part]"; empty = undated; nil = nothing understood.
    let expect: [String]?
    var deadline = false
    /// The end of a spoken range ("13'ten 15'e kadar") as "HH:MM"; nil when no end was read.
    var end: String? = nil
    var testDescription: String { "\(text) @ \(now.day) \(now.time)" }
}

private let monday = now("2026-11-30", "18:10")
private let wednesday = now("2026-12-02", "09:00")
private let friday = now("2026-12-04", "10:00")

private let cases: [DateCase] = [
    .init(text: "bugün", now: saturday, expect: ["2026-11-28"]),
    .init(text: "yarın", now: saturday, expect: ["2026-11-29"]),
    .init(text: "öbür gün", now: saturday, expect: ["2026-11-30"]),
    .init(text: "yarından sonra", now: saturday, expect: ["2026-11-30"]),
    .init(text: "pazartesi", now: saturday, expect: ["2026-11-30"]),
    .init(text: "salı", now: saturday, expect: ["2026-12-01"]),
    .init(text: "çarşamba", now: saturday, expect: ["2026-12-02"]),
    .init(text: "perşembe", now: saturday, expect: ["2026-12-03"]),
    .init(text: "cuma", now: saturday, expect: ["2026-12-04"]),
    .init(text: "cumartesi", now: saturday, expect: ["2026-11-28", "2026-12-05"]),
    .init(text: "pazar", now: saturday, expect: ["2026-11-29"]),
    .init(text: "Cuma", now: friday, expect: ["2026-12-04", "2026-12-11"]),
    .init(text: "pazara kadar", now: saturday, expect: ["2026-11-29"], deadline: true),
    .init(text: "cumaya kadar bitirmem lazım", now: saturday, expect: ["2026-12-04"], deadline: true),
    .init(text: "perşembeye kadar", now: saturday, expect: ["2026-12-03"], deadline: true),
    // "haftaya <gün>": that weekday in next calendar week (weeks start on Monday), one reading every day.
    .init(text: "haftaya salı", now: saturday, expect: ["2026-12-01"]),
    .init(text: "haftaya salı", now: now("2026-11-29", "12:00"), expect: ["2026-12-01"]),
    .init(text: "haftaya salı", now: monday, expect: ["2026-12-08"]),
    .init(text: "haftaya salı", now: now("2026-12-01", "12:00"), expect: ["2026-12-08"]),
    .init(text: "haftaya salı", now: wednesday, expect: ["2026-12-08"]),
    .init(text: "haftaya salı", now: friday, expect: ["2026-12-08"]),
    .init(text: "haftaya cuma", now: friday, expect: ["2026-12-11"]),
    .init(text: "haftaya pazar", now: saturday, expect: ["2026-12-06"]),
    .init(text: "haftaya bugün", now: saturday, expect: ["2026-12-05"]),
    .init(text: "gelecek cuma", now: saturday, expect: ["2026-12-04", "2026-12-11"]),
    .init(text: "önümüzdeki cuma", now: saturday, expect: ["2026-12-04"]),
    .init(text: "bu cuma", now: saturday, expect: ["2026-12-04"]),
    .init(text: "lab report'un deadline'ı haftaya salı", now: saturday, expect: ["2026-12-01"], deadline: true),
    .init(text: "akşam", now: saturday, expect: ["2026-11-28 evening"]),
    .init(text: "sabah", now: saturday, expect: ["2026-11-29 morning"]),
    .init(text: "öğlen", now: saturday, expect: ["2026-11-28 noon"]),
    .init(text: "gece", now: saturday, expect: ["2026-11-28 night"]),
    .init(text: "yarın akşam", now: saturday, expect: ["2026-11-29 evening"]),
    .init(text: "bu akşama kadar", now: saturday, expect: ["2026-11-28 evening"], deadline: true),
    .init(text: "23:59", now: saturday, expect: ["2026-11-28 23:59"]),
    .init(text: "16.30", now: saturday, expect: ["2026-11-28 16:30"]),
    .init(text: "saat 5", now: saturday, expect: ["2026-11-28 17:00"]),
    .init(text: "dört buçukta", now: saturday, expect: ["2026-11-28 16:30"]),
    .init(text: "saat 10'da", now: saturday, expect: ["2026-11-28 22:00", "2026-11-29 10:00"]),
    // A bare 9, 10 or 11 is the morning one; 7 and 8 keep two readings; a passed morning today leaves the evening.
    .init(text: "salı 10'da", now: saturday, expect: ["2026-12-01 10:00"]),
    .init(text: "yarın 11'de", now: saturday, expect: ["2026-11-29 11:00"]),
    .init(text: "yarın saat 9", now: saturday, expect: ["2026-11-29 09:00"]),
    .init(text: "yarın on birde", now: saturday, expect: ["2026-11-29 11:00"]),
    .init(text: "11'de", now: now("2026-11-28", "08:00"), expect: ["2026-11-28 11:00"]),
    .init(text: "bugün 11'de", now: saturday, expect: ["2026-11-28 23:00"]),
    .init(text: "yarın gece 11'de", now: saturday, expect: ["2026-11-29 23:00"]),
    .init(text: "yarın akşam 10'da", now: saturday, expect: ["2026-11-29 22:00"]),
    .init(text: "yarın 8'de", now: saturday, expect: ["2026-11-29 08:00", "2026-11-29 20:00"]),
    .init(text: "yarın 7'de", now: saturday, expect: ["2026-11-29 07:00", "2026-11-29 19:00"]),
    .init(text: "yarın 9'dan 11'e kadar", now: saturday, expect: ["2026-11-29 09:00"], end: "11:00"),
    .init(text: "yarın 9'dan akşama kadar", now: saturday, expect: ["2026-11-29 09:00", "2026-11-29 21:00"]),
    .init(text: "yarın sabah 9'da", now: saturday, expect: ["2026-11-29 09:00"]),
    .init(text: "akşam 7", now: saturday, expect: ["2026-11-28 19:00"]),
    .init(text: "gece 11'de", now: saturday, expect: ["2026-11-28 23:00"]),
    .init(text: "öğleden sonra 3'te", now: saturday, expect: ["2026-11-28 15:00"]),
    .init(text: "on birde", now: saturday, expect: ["2026-11-28 23:00", "2026-11-29 11:00"]),
    .init(text: "pazartesi dörtte randevum var, diş hekimi", now: saturday, expect: ["2026-11-30 16:00"]),
    // An hour said as a starting point ("from 13").
    .init(text: "bugün 13'ten", now: saturday, expect: ["2026-11-28 13:00"]),
    .init(text: "yarın dörtten sonra", now: saturday, expect: ["2026-11-29 16:00"]),
    // A spoken range: the start is the time; the end is read (with its own part of day) for the length.
    .init(text: "bugün 13'ten akşam on buçuğa kadar", now: saturday, expect: ["2026-11-28 13:00"], end: "22:30"),
    .init(text: "13'ten on buçuğa kadar", now: saturday, expect: ["2026-11-28 13:00"], end: "22:30"),
    .init(text: "yarın 14'ten 16'ya kadar", now: saturday, expect: ["2026-11-29 14:00"], end: "16:00"),
    .init(text: "yarın 2'den akşam 8'e kadar", now: saturday, expect: ["2026-11-29 14:00"], end: "20:00"),
    .init(text: "yarın 9'dan akşam 8'e kadar", now: saturday, expect: ["2026-11-29 09:00"], end: "20:00"),
    .init(text: "yarın 13-15 arası", now: saturday, expect: ["2026-11-29 13:00"], end: "15:00"),
    .init(text: "yarın 13 ile 15 arası", now: saturday, expect: ["2026-11-29 13:00"], end: "15:00"),
    .init(text: "yarın 13:00-15:30", now: saturday, expect: ["2026-11-29 13:00"], end: "15:30"),
    .init(text: "bugün 22'den 1'e kadar", now: saturday, expect: ["2026-11-28 22:00"], end: "01:00"),
    .init(text: "2-3 gün sonra", now: saturday, expect: ["2026-12-01"]),
    // One end only: "after 13" is read from 13:00; "until 10:30" is a deadline, never a start.
    .init(text: "13'ten sonra", now: saturday, expect: ["2026-11-28 13:00"]),
    .init(text: "on buçuğa kadar", now: saturday, expect: ["2026-11-28 22:30", "2026-11-29 10:30"], deadline: true),
    .init(text: "akşam on buçuğa kadar", now: saturday, expect: ["2026-11-28 22:30"], deadline: true),
    .init(text: "beşe kadar", now: saturday, expect: ["2026-11-28 17:00"], deadline: true),
    .init(text: "bugün akşam yedide Coffs'ta ders çalışırım ya", now: saturday, expect: ["2026-11-28 19:00"]),
    .init(text: "yarın akşam Mert'le meeting var saat sekizde, online", now: saturday, expect: ["2026-11-29 20:00"]),
    .init(text: "ayın 3'ü", now: saturday, expect: ["2026-12-03"]),
    .init(text: "ayın 30'u", now: saturday, expect: ["2026-11-30"]),
    .init(text: "ayın 31'i", now: saturday, expect: ["2026-12-31"]),
    .init(text: "3 aralık", now: saturday, expect: ["2026-12-03"]),
    .init(text: "12 ocakta", now: saturday, expect: ["2027-01-12"]),
    .init(text: "iki gün sonra", now: saturday, expect: ["2026-11-30"]),
    .init(text: "üç gün sonra", now: saturday, expect: ["2026-12-01"]),
    .init(text: "bir hafta sonra", now: saturday, expect: ["2026-12-05"]),
    .init(text: "10 gün sonra", now: saturday, expect: ["2026-12-08"]),
    .init(text: "hafta sonu", now: saturday, expect: ["2026-11-28", "2026-11-29"]),
    .init(text: "hafta sonu", now: wednesday, expect: ["2026-12-05", "2026-12-06"]),
    .init(text: "hafta sonuna kadar", now: wednesday, expect: ["2026-12-06"], deadline: true),
    .init(text: "haftaya hafta sonu", now: wednesday, expect: ["2026-12-12", "2026-12-13"]),
    .init(text: "cuma günü kuaföre gideceğim, yok yok cuma değil perşembe", now: saturday, expect: ["2026-12-03"]),
    .init(text: "yarınki fizik iptal olmuş ya", now: monday, expect: ["2026-12-01"]),
    .init(text: "bir ara pasaportu yenilemem lazım", now: saturday, expect: []),
    .init(text: "ya bu dönem çok yoruldum", now: saturday, expect: nil),
    .init(text: "onu yazmam lazım, online", now: saturday, expect: nil),
]

@Test(arguments: cases)
func resolvesTurkishDate(_ c: DateCase) {
    let r = TurkishDates.resolve(c.text, now: c.now)
    // The mixed table (the reducer's default) reads every Turkish phrase the same way.
    #expect(TableDateResolver(.mixed).resolve(c.text, now: c.now) == r)
    guard let expect = c.expect else {
        #expect(r == nil)
        return
    }
    if expect.isEmpty {
        #expect(r?.isUndated == true || r == nil, "\(String(describing: r))")
        return
    }
    #expect(r?.candidates.map(\.description) == expect)
    #expect(r?.isDeadline == c.deadline)
    #expect(r?.end?.hhmm == c.end)
}

@Test func ambiguityIsReportedNotGuessed() {
    #expect(TurkishDates.resolve("gelecek salı", now: saturday)!.isAmbiguous)
    #expect(!TurkishDates.resolve("gelecek salı", now: now("2026-11-30", "09:00"))!.isAmbiguous)
}

@Test func haftayaHasOneReadingOnEveryDayOfTheWeek() {
    for k in 0..<7 {
        let today = day("2026-11-30").adding(days: k)
        for d in Weekday.allCases {
            let r = TurkishDates.resolve("haftaya \(["pazartesi", "salı", "çarşamba", "perşembe", "cuma", "cumartesi", "pazar"][d.index])",
                                         now: Now(day: today, time: time("12:00")))
            #expect(r?.candidates == [Moment(day("2026-12-07").adding(days: d.index))], "\(today) \(d)")
        }
    }
}

@Test func istanbulClockIsInjected() throws {
    // 2026-11-28 21:30 UTC is 2026-11-29 00:30 in Istanbul (UTC+3).
    let instant = Date(timeIntervalSince1970: 1_795_901_400)
    let n = Now(instant, calendar: .offload)
    #expect(n.day == day("2026-11-29"))
    #expect(n.time == time("00:30"))
    #expect(n.day.weekday == .sun)
    #expect(Calendar.offload.firstWeekday == 2)
}

@Test func theDevicesZoneCanBePassedIn() throws {
    // The same instant: Sunday 00:30 in Istanbul, still Saturday 16:30 in New York.
    let instant = Date(timeIntervalSince1970: 1_795_901_400)
    let ny = Calendar.offload(in: TimeZone(identifier: "America/New_York")!)
    #expect(Now(instant, calendar: ny) == now("2026-11-28", "16:30"))
    #expect(ny.firstWeekday == 2 && ny.identifier == .gregorian)
    #expect(Calendar.offload == Calendar.offload(in: TimeZone(identifier: "Europe/Istanbul")!), "the default stays Istanbul")
    #expect(Now(instant) == now("2026-11-29", "00:30"), "no zone passed: Istanbul")
}

@Test func promptTableStartsToday() {
    let lines = TurkishDates.promptTable(now: saturday)
    #expect(lines.count == 14)
    #expect(lines[0] == "2026-11-28 Cmt 28 Kas (bugün)")
    #expect(lines[1] == "2026-11-29 Paz 29 Kas (yarın)")
    #expect(lines[3] == "2026-12-01 Sal 1 Ara")
}

@Test func dayMathIsCivil() {
    #expect(Day(iso: "2026-02-29") == nil)
    #expect(Day(iso: "2028-02-29") != nil)
    #expect(Day(iso: "2026-1-05") == nil)
    #expect(day("2026-12-31").adding(days: 1) == day("2027-01-01"))
    #expect(day("2026-11-30").weekday == .mon)
    #expect(day("2026-11-28").weekStart == day("2026-11-23"))
}
