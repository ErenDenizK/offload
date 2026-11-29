import Testing
@testable import OffloadCore

private let afternoon = now("2026-11-28", "14:20")

/// The skeleton's Saturday: "17:00 Grup toplantısı · 19:00 Coffs".
private func saturdayState(small: Int = 2) -> OffloadState {
    var things = [
        Thing(id: "coffs", title: "Coffs", when: .time(afternoon.day, time("19:00")), minutes: 180),
        Thing(id: "grup", title: "Grup toplantısı", kind: .fixed, when: .time(afternoon.day, time("17:00"))),
        Thing(id: "eski", title: "İptal", kind: .fixed, state: .dropped, when: .time(afternoon.day, time("15:00"))),
        Thing(id: "fizik", title: "Fizik I", kind: .fixed, when: .weekly(.tue, time("11:00")), minutes: 110),
    ]
    things += (0..<small).map { Thing(id: ThingID("s\($0)"), title: "Küçük iş \($0)", when: .day(afternoon.day, part: nil)) }
    return OffloadState(things: things)
}

@Test func dayLineListsFixedEntriesInClockOrderAndFreeGaps() {
    let s = DayView.summary(saturdayState(), on: afternoon.day, now: afternoon)
    #expect(s.entries.map(\.title) == ["Grup toplantısı", "Coffs"])
    #expect(s.entries.map(\.start.hhmm) == ["17:00", "19:00"])
    #expect(s.gaps == [Gap(from: 14 * 60 + 20, to: 17 * 60), Gap(from: 18 * 60, to: 19 * 60), Gap(from: 22 * 60, to: 23 * 60)])
    #expect(s.freeHours == (160 + 60 + 60) / 60.0)
    #expect(s.entryHours == 4)
    #expect(s.thingCount == 3)  // two small things and the Coffs time block; fixed entries are not things
    #expect(s.weight == .light)
}

@Test func weeklyEntriesShowOnTheirWeekday() {
    let tuesday = day("2026-12-01")
    let s = DayView.summary(saturdayState(), on: tuesday, now: afternoon)
    #expect(s.entries.map(\.title) == ["Fizik I"])
    #expect(s.gaps == [Gap(from: 8 * 60, to: 11 * 60), Gap(from: 12 * 60 + 50, to: 23 * 60)])
}

@Test func moreThanSixThingsIsAFullDay() {
    #expect(DayView.summary(saturdayState(small: 5), on: afternoon.day, now: afternoon).weight == .light)
    #expect(DayView.summary(saturdayState(small: 6), on: afternoon.day, now: afternoon).weight == .full)
}

@Test func sharesOverTheFreeHoursMakeAFullDay() {
    var st = saturdayState(small: 0)
    st.things.append(Thing(id: "p", title: "Proje", deadline: Deadline(day: afternoon.day),
                           work: Work(unit: .hours, total: 5, shares: [Share(day: afternoon.day, amount: 5)])))
    let s = DayView.summary(st, on: afternoon.day, now: afternoon)
    #expect(s.shareHours == 5)
    #expect(s.freeHours < 5)
    #expect(s.weight == .full)
}

@Test func shortGapsAreNotNamed() {
    let st = OffloadState(things: [
        Thing(id: "a", title: "A", kind: .fixed, when: .time(afternoon.day, time("15:00"))),
        Thing(id: "b", title: "B", kind: .fixed, when: .time(afternoon.day, time("16:20"))),
    ])
    let s = DayView.summary(st, on: afternoon.day, now: afternoon)
    #expect(!s.gaps.contains { $0.from == 16 * 60 })  // 16:00–16:20 is too short to name
    #expect(s.gaps.first == Gap(from: 14 * 60 + 20, to: 15 * 60))
}
