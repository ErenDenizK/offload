import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

private func state(_ json: String, _ n: Now = saturday) throws -> OffloadState {
    let out = Reducer.reduce(OffloadState(), try ops(json), now: n)
    #expect(out.rejected.isEmpty, "\(out.rejected)")
    return out.state
}

@Test func headerFollowsTheLadder() throws {
    #expect(Home.header(OffloadState(), now: saturday) == .init(header: .open, tomorrow: false))
    let light = try state(#"{"ops":[{"op":"add","title":"Çamaşırları as","day":"2026-11-28"}]}"#)
    #expect(Home.header(light, now: saturday).header == .light)

    let due = try state(#"{"ops":[{"op":"add","title":"Rapor","deadline":"2026-11-28","deadline_time":"19:00"}]}"#)
    #expect(Home.header(due, now: saturday).header == .deadline(title: "Rapor", part: .evening))
    let longDue = try state(#"{"ops":[{"op":"add","title":"Veri yapıları ödevinin son raporu","deadline":"2026-11-28"}]}"#)
    #expect(Home.header(longDue, now: saturday).header == .deadline(title: nil, part: nil))

    let overlap = try state(#"{"ops":[{"op":"add","title":"Fizik","kind":"fixed","day":"2026-11-28","time":"18:00","minutes":90},{"op":"add","title":"Dişçi","kind":"fixed","day":"2026-11-28","time":"19:00"}]}"#)
    #expect(Home.header(overlap, now: saturday).header == .overlap(.evening))

    let heavy = try state(#"{"ops":[{"op":"add","title":"Tez","hours":40,"deadline":"2026-11-29"}]}"#)
    #expect(Home.header(heavy, now: saturday).header == .tooMuch)

    let items = (1...7).map { "{\"op\":\"add\",\"title\":\"Şey \($0)\",\"day\":\"2026-11-28\"}" }.joined(separator: ",")
    let many = try state("{\"ops\":[\(items)]}")
    #expect(Home.header(many, now: saturday).header == .full)
}

@Test func fromTenAtNightTheHeaderTalksAboutTomorrow() throws {
    let s = try state(#"{"ops":[{"op":"add","title":"Çamaşırları as","day":"2026-11-29"}]}"#)
    let line = Home.header(s, now: now("2026-11-28", "22:30"))
    #expect(line == .init(header: .light, tomorrow: true))
}

@Test func dayLineListsTimedEntriesStillAhead() throws {
    let s = try sampleState()
    #expect(Home.dayLine(s, now: saturday).map(\.title) == ["Dişçi"])
    #expect(Home.dayLine(s, now: now("2026-11-28", "17:30")).isEmpty)
}

@Test func sectionsHideNothing() throws {
    let s = try sampleState()
    let sec = Home.sections(s, now: saturday)
    #expect(sec.today.map(\.id) == ["n1", "n4", "n6"], "small thing, today's share, then closed today")
    #expect(sec.later.map(\.id) == ["n5"])
    let open = s.things.filter { $0.state == .open && $0.kind == .thing }.map(\.id)
    #expect(Set(open).isSubset(of: Set((sec.today + sec.later).map(\.id))))
}

@Test func detailAndFactsArePlainFacts() throws {
    let s = try sampleState()
    let work = s["n4"]!
    #expect(Home.detail(work, now: saturday).first == .area(.school))
    #expect(Home.detail(work, now: saturday).contains(.deadline(Deadline(day: day("2026-12-04")), .daysLeft(6))))
    let facts = Home.facts(work, now: saturday)
    #expect(facts.first == .work(total: 20, remaining: 20, unit: .hours))
    #expect(Home.facts(s["n6"]!, now: saturday) == [.undated])
    #expect(Home.facts(s["n1"]!, now: saturday) == [.on(day("2026-11-28"), offset: 0, part: nil)])
    // A passed deadline is a fact about the deadline, never "late".
    let fact = Home.detail(s["n5"]!, now: now("2026-12-02", "09:00")).last
    #expect(fact == .deadline(Deadline(day: day("2026-11-30"), time: time("17:00")), .passed(daysAgo: 2)))
}

@Test func popChoices() throws {
    let s = try sampleState()
    #expect(Home.choices(s["n1"]!, now: saturday).map(\.kind) == [.done, .notToday, .drop])
    #expect(Home.choices(s["n5"]!, now: saturday).map(\.kind) == [.done, .toToday, .drop], "not on today: no 'bugün değil'")
    #expect(Home.choices(s["n4"]!, now: saturday).map(\.kind) == [.done, .less, .notToday, .whole])
    #expect(Home.choices(s["n2"]!, now: saturday).isEmpty, "fixed entries pass")
    #expect(Home.choices(s["n6"]!, now: saturday).map(\.kind) == [.restore], "closed: the way back")
    // Every choice, sub-menus included, is accepted by the reducer.
    func all(_ cs: [Home.Choice]) -> [Home.Choice] { cs.flatMap { $0.next.isEmpty ? [$0] : all($0.next) } }
    for t in s.things {
        for c in all(Home.choices(t, now: saturday)) {
            #expect(Reducer.reduce(s, [Op(c.action!)], now: saturday).rejected.isEmpty, "\(t.id) \(c.kind)")
        }
    }
}

@Test func placedSummaryFromApplied() throws {
    #expect(PlacedSummary([]) == .heard)
    #expect(PlacedSummary(try ops(#"{"ops":[{"op":"add","title":"a"},{"op":"add","title":"b"},{"op":"add","title":"c"}]}"#)) == .addedMany(3))
    #expect(PlacedSummary(try ops(#"{"ops":[{"op":"add","title":"a"},{"op":"close","id":"n1"}]}"#)) == .many)
    #expect(PlacedSummary([Op(.notToday("n1"))]) == .notToday)
}

@Test func calendarDateRoundTrips() {
    let d = Calendar.offload.date(day("2026-11-28"), time("16:05"))!
    #expect(Now(d, calendar: .offload) == now("2026-11-28", "16:05"))
}

@Test func languageFromLocaleCode() {
    #expect(AppLanguage(code: "tr") == .turkish)
    #expect(AppLanguage(code: "en-GB") == .english)
    #expect(AppLanguage(code: "de") == .turkish)
    #expect(AppLanguage(code: nil) == .turkish)
}

@Test func theLanguageOnlyChangesTheLanguageLine() {
    let tr = Agent.system(.turkish), en = Agent.system(.english)
    #expect(tr.hasSuffix("in Turkish.") && en.hasSuffix("in English."))
    #expect(tr.dropLast("Turkish.".count) == en.dropLast("English.".count))
}

@Test func afterMidnightTheHeaderStillTalksAboutTheComingDay() throws {
    let s = try state(#"{"ops":[{"op":"add","title":"Çamaşırları as","day":"2026-11-29"}]}"#)
    #expect(Home.header(s, now: now("2026-11-29", "00:30")).tomorrow)
    #expect(!Home.header(s, now: now("2026-11-29", "04:00")).tomorrow)
}

@Test func dateTablesForEveryDateLanguage() {
    #expect(DateTables.table(for: DateLanguage.turkish).dayTable(saturday) == TurkishDateTable().dayTable(saturday))
    #expect(DateTables.table(for: DateLanguage.english).nowLine(saturday) == "Saturday 28 November 2026, 12:40")
    #expect(DateTables.table(for: DateLanguage.english).dayTable(saturday)[0] == "2026-11-28 Sat 28 Nov (today)")
    #expect(DateTables.table(for: DateLanguage.mixed).dayTable(saturday)[1] == "2026-11-29 Paz/Sun 29 Kas/Nov (yarın/tomorrow)")
}

/// Decision log §69, the lead's copy decision: a time or part of day that passed on an earlier day shows when it was,
/// as a plain fact, in the row's detail and in the pop's sentence before the request; never for a closed thing, a
/// bare day, or a time today.
@Test func aPassedTimeOrPartIsShownAsWhenItWas() throws {
    let friday = now("2026-11-27", "09:00"), monday = now("2026-11-30", "09:00")
    let state = Reducer.reduce(OffloadState(), [
        Op(.add(NewThing(title: "Annemi ara", when: .time(friday.day, time("15:00"))))),
        Op(.add(NewThing(title: "Spor", when: .day(friday.day, part: .evening)))),
        Op(.add(NewThing(title: "Kitap", when: .day(friday.day, part: nil)))),
        Op(.add(NewThing(title: "Ekmek al", when: .time(friday.day, time("10:00"))))),
    ], now: friday).state
    let closed = Reducer.reduce(state, [Op(.close("n4"))], now: friday).state
    #expect(Home.detail(state["n1"]!, now: saturday).contains(.passed(friday.day, offset: -1, time: time("15:00"), part: nil)))
    #expect(Home.detail(state["n2"]!, now: monday).contains(.passed(friday.day, offset: -3, time: nil, part: .evening)))
    #expect(!Home.detail(state["n3"]!, now: saturday).contains { if case .passed = $0 { true } else { false } }, "a bare day")
    #expect(!Home.detail(closed["n4"]!, now: saturday).contains { if case .passed = $0 { true } else { false } }, "closed")
    #expect(!Home.detail(state["n1"]!, now: friday).contains { if case .passed = $0 { true } else { false } }, "today")
    let said = Home.sentence(state["n1"]!, in: state, now: saturday).map(\.say)
    #expect(said == [.passed(friday.day, offset: -1, time: time("15:00"), part: nil), .closeIfDone])
}
