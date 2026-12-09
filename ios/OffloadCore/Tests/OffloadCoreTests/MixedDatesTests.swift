import Testing
@testable import OffloadCore

private let monday = now("2026-11-30", "09:00")
private let wednesday = now("2026-12-02", "09:00")
private let mixed = TableDateResolver(.mixed)

/// English and mixed Turkish/English phrases (the owner speaks Turkish with English words in it).
private let cases: [DateCase] = [
    // English
    .init(text: "today", now: saturday, expect: ["2026-11-28"]),
    .init(text: "tomorrow", now: saturday, expect: ["2026-11-29"]),
    .init(text: "tonight", now: saturday, expect: ["2026-11-28 evening"]),
    .init(text: "day after tomorrow", now: saturday, expect: ["2026-11-30"]),
    .init(text: "the day after tomorrow", now: saturday, expect: ["2026-11-30"]),
    .init(text: "Monday", now: saturday, expect: ["2026-11-30"]),
    .init(text: "Tuesday", now: saturday, expect: ["2026-12-01"]),
    .init(text: "wed", now: saturday, expect: ["2026-12-02"]),
    .init(text: "Thursday", now: saturday, expect: ["2026-12-03"]),
    .init(text: "Fri", now: saturday, expect: ["2026-12-04"]),
    .init(text: "Saturday", now: saturday, expect: ["2026-11-28", "2026-12-05"]),
    .init(text: "Sunday", now: saturday, expect: ["2026-11-29"]),
    .init(text: "next Tuesday", now: saturday, expect: ["2026-12-01"]),
    .init(text: "next Tuesday", now: monday, expect: ["2026-12-08"]),
    .init(text: "next Friday", now: wednesday, expect: ["2026-12-11"]),
    .init(text: "this Friday", now: saturday, expect: ["2026-12-04"]),
    .init(text: "coming Friday", now: saturday, expect: ["2026-12-04"]),
    .init(text: "weekend", now: saturday, expect: ["2026-11-28", "2026-11-29"]),
    .init(text: "this weekend", now: wednesday, expect: ["2026-12-05", "2026-12-06"]),
    .init(text: "next weekend", now: wednesday, expect: ["2026-12-12", "2026-12-13"]),
    .init(text: "by the weekend", now: wednesday, expect: ["2026-12-06"], deadline: true),
    .init(text: "in two days", now: saturday, expect: ["2026-11-30"]),
    .init(text: "in 2 days", now: saturday, expect: ["2026-11-30"]),
    .init(text: "in a week", now: saturday, expect: ["2026-12-05"]),
    .init(text: "in 3 weeks", now: saturday, expect: ["2026-12-19"]),
    .init(text: "two days later", now: saturday, expect: ["2026-11-30"]),
    .init(text: "by Friday", now: saturday, expect: ["2026-12-04"], deadline: true),
    .init(text: "until Monday", now: saturday, expect: ["2026-11-30"], deadline: true),
    .init(text: "due tomorrow", now: saturday, expect: ["2026-11-29"], deadline: true),
    .init(text: "5 pm", now: saturday, expect: ["2026-11-28 17:00"]),
    .init(text: "5pm", now: saturday, expect: ["2026-11-28 17:00"]),
    .init(text: "5:30pm", now: saturday, expect: ["2026-11-28 17:30"]),
    .init(text: "at 5", now: saturday, expect: ["2026-11-28 17:00"]),
    .init(text: "at 7", now: saturday, expect: ["2026-11-28 19:00", "2026-11-29 07:00"]),
    .init(text: "9 am", now: saturday, expect: ["2026-11-29 09:00"]),
    .init(text: "12 pm", now: saturday, expect: ["2026-11-29 12:00"]),
    .init(text: "12 am", now: saturday, expect: ["2026-11-29 00:00"]),
    .init(text: "noon tomorrow", now: saturday, expect: ["2026-11-29 12:00"]),
    .init(text: "midnight", now: saturday, expect: ["2026-11-28 23:59"]),
    .init(text: "tomorrow morning", now: saturday, expect: ["2026-11-29 morning"]),
    .init(text: "in the morning", now: saturday, expect: ["2026-11-29 morning"]),
    .init(text: "tomorrow evening at 8", now: saturday, expect: ["2026-11-29 20:00"]),
    .init(text: "tonight at 9", now: saturday, expect: ["2026-11-28 21:00"]),
    .init(text: "Friday at 3 pm", now: saturday, expect: ["2026-12-04 15:00"]),
    .init(text: "December 3", now: saturday, expect: ["2026-12-03"]),
    .init(text: "dec 3rd", now: saturday, expect: ["2026-12-03"]),
    .init(text: "3rd of January", now: saturday, expect: ["2027-01-03"]),
    .init(text: "the 3rd", now: saturday, expect: ["2026-12-03"]),
    .init(text: "jan 12", now: saturday, expect: ["2027-01-12"]),
    .init(text: "someday", now: saturday, expect: []),
    // A spoken range: the start is the time, the end gives the length.
    .init(text: "from 1 pm to 10:30 pm", now: saturday, expect: ["2026-11-28 13:00"], end: "22:30"),
    .init(text: "tomorrow from 2 to 4", now: saturday, expect: ["2026-11-29 14:00"], end: "16:00"),
    .init(text: "tomorrow 2 until 4", now: saturday, expect: ["2026-11-29 14:00"], end: "16:00"),
    .init(text: "tomorrow between 2 and 4", now: saturday, expect: ["2026-11-29 14:00"], end: "16:00"),
    .init(text: "tomorrow 14:00-16:00", now: saturday, expect: ["2026-11-29 14:00"], end: "16:00"),
    .init(text: "tomorrow from 9 am to 8 in the evening", now: saturday, expect: ["2026-11-29 09:00"], end: "20:00"),
    .init(text: "2 to 3 days later", now: saturday, expect: ["2026-12-01"]),
    // A bare 9, 10 or 11 is the morning one; 7 and 8 keep two readings.
    .init(text: "tomorrow at 11", now: saturday, expect: ["2026-11-29 11:00"]),
    .init(text: "tomorrow at 10", now: saturday, expect: ["2026-11-29 10:00"]),
    .init(text: "at 9", now: now("2026-11-28", "08:00"), expect: ["2026-11-28 09:00"]),
    .init(text: "tomorrow night at 11", now: saturday, expect: ["2026-11-29 23:00"]),
    .init(text: "tomorrow at 8", now: saturday, expect: ["2026-11-29 08:00", "2026-11-29 20:00"]),
    .init(text: "tomorrow 9 to 5", now: saturday, expect: ["2026-11-29 09:00"], end: "17:00"),
    // One end only.
    .init(text: "after 1 pm", now: saturday, expect: ["2026-11-28 13:00"]),
    .init(text: "until 10:30 pm", now: saturday, expect: ["2026-11-28 22:30"], deadline: true),
    // Mixed, inside one phrase
    .init(text: "meeting yarın 3 pm", now: saturday, expect: ["2026-11-29 15:00"]),
    .init(text: "Friday akşam", now: saturday, expect: ["2026-12-04 evening"]),
    .init(text: "deadline cuma", now: saturday, expect: ["2026-12-04"], deadline: true),
    .init(text: "Friday'e kadar", now: saturday, expect: ["2026-12-04"], deadline: true),
    .init(text: "Monday'de", now: saturday, expect: ["2026-11-30"]),
    .init(text: "saat 5'te", now: saturday, expect: ["2026-11-28 17:00"]),
    .init(text: "akşam 5", now: saturday, expect: ["2026-11-28 17:00"]),
    .init(text: "tomorrow akşam 7'de", now: saturday, expect: ["2026-11-29 19:00"]),
    .init(text: "haftaya Friday", now: saturday, expect: ["2026-12-04"]),
    .init(text: "next salı", now: saturday, expect: ["2026-12-01"]),
    .init(text: "gelecek Friday", now: saturday, expect: ["2026-12-04", "2026-12-11"]),
    .init(text: "bu Friday", now: saturday, expect: ["2026-12-04"]),
    .init(text: "this cuma", now: saturday, expect: ["2026-12-04"]),
    .init(text: "yarın 9 am", now: saturday, expect: ["2026-11-29 09:00"]),
    .init(text: "cuma 17.30'da", now: saturday, expect: ["2026-12-04 17:30"]),
    .init(text: "deadline'ı next Monday", now: saturday, expect: ["2026-11-30"], deadline: true),
    .init(text: "lab report by Friday 5 pm", now: saturday, expect: ["2026-12-04 17:00"], deadline: true),
    .init(text: "Cuma günü 5 pm", now: saturday, expect: ["2026-12-04 17:00"]),
    .init(text: "2 gün sonra", now: saturday, expect: ["2026-11-30"]),
    .init(text: "in iki days", now: saturday, expect: ["2026-11-30"]),
    .init(text: "carsamba", now: saturday, expect: ["2026-12-02"]),
    .init(text: "persembeye kadar", now: saturday, expect: ["2026-12-03"], deadline: true),
    .init(text: "ogleden sonra 3te", now: saturday, expect: ["2026-11-28 15:00"]),
    .init(text: "3 Aralık at 10:30", now: saturday, expect: ["2026-12-03 10:30"]),
    .init(text: "2026-12-10", now: saturday, expect: ["2026-12-10"]),
    .init(text: "online meeting", now: saturday, expect: nil),
    .init(text: "I sat there", now: saturday, expect: nil),
    .init(text: "arabayı sat", now: saturday, expect: nil),
]

@Test(arguments: cases)
func resolvesMixedDate(_ c: DateCase) {
    let r = mixed.resolve(c.text, now: c.now)
    guard let expect = c.expect else {
        #expect(r == nil, "\(String(describing: r))")
        return
    }
    if expect.isEmpty {
        #expect(r?.isUndated == true)
        return
    }
    #expect(r?.candidates.map(\.description) == expect)
    #expect(r?.isDeadline == c.deadline)
    #expect(r?.end?.hhmm == c.end)
}

@Test(arguments: ["haftaya", "gelecek hafta", "next week"])
func nextWeekIsAWeekNotADay(_ text: String) throws {
    let r = try #require(mixed.resolve(text, now: saturday))
    #expect(r.isWeek)
    #expect(r.candidates == [Moment(day("2026-11-30"))])
}

@Test func eachLanguageReadsOnlyItsOwnTable() {
    let tr = TableDateResolver(.turkish), en = TableDateResolver(.english)
    #expect(tr.resolve("tomorrow", now: saturday) == nil)
    #expect(en.resolve("yarın", now: saturday) == nil)
    #expect(en.resolve("tomorrow", now: saturday)?.candidates == [Moment(day("2026-11-29"))])
    #expect(tr.resolve("yarın", now: saturday)?.candidates == [Moment(day("2026-11-29"))])
    #expect(DateLanguage.allCases.map { TableDateResolver($0).language } == DateLanguage.allCases)
}

@Test func promptTableInEachLanguage() {
    #expect(TableDateResolver(.turkish).promptTable(now: saturday, days: 2) == ["2026-11-28 Cmt 28 Kas (bugün)", "2026-11-29 Paz 29 Kas (yarın)"])
    #expect(TableDateResolver(.english).promptTable(now: saturday, days: 1) == ["2026-11-28 Sat 28 Nov (today)"])
    #expect(TableDateResolver(.mixed).promptTable(now: saturday, days: 1) == ["2026-11-28 Cmt/Sat 28 Kas/Nov (bugün/today)"])
    #expect(TableDateResolver(.mixed).promptTable(now: saturday, days: 14).count == 14)
}
