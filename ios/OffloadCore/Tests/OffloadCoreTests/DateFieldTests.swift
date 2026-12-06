import Testing
@testable import OffloadCore

/// Every date field accepts words, an absolute value, or both. Three outcomes, tested one by one.
private func reduce(_ ops: [Op], _ s: OffloadState = OffloadState()) -> Outcome { Reducer.reduce(s, ops, now: saturday) }
private func add(_ n: NewThing, when: String? = nil, deadline: String? = nil) -> Op {
    var said: [DateField: String] = [:]
    said[.when] = when
    said[.deadline] = deadline
    return Op(.add(n), said: said)
}

@Test func resolvedWordsWinOverTheModelsArithmetic() {
    // The model computed the 25th; the words say tomorrow evening at 7. Code does the calendar math.
    let out = reduce([add(NewThing(title: "Annemi ara", when: .time(day("2026-12-25"), time("19:00"))), when: "yarın akşam 7'de")])
    #expect(out.state.things[0].when == .time(day("2026-11-29"), time("19:00")))
    #expect(out.questions.isEmpty)
}

@Test func aSpokenRangeGivesTheStartAndTheLength() {
    // Live, 2026-12-06: the end of the range was taken as the time (22:00). The start is the time;
    // end minus start wins over the model's minutes.
    for (words, when, minutes) in [("bugün 13'ten akşam on buçuğa kadar", When.time(day("2026-11-28"), time("13:00")), 570),
                                   ("tomorrow from 2 to 4", When.time(day("2026-11-29"), time("14:00")), 120)] {
        let out = reduce([add(NewThing(title: "Sinema", kind: .fixed, when: .time(day("2026-11-28"), time("13:00")), minutes: 60), when: words)])
        #expect(out.questions.isEmpty, "\(words)")
        #expect(out.state.things.first?.when == when, "\(words)")
        #expect(out.state.things.first?.minutes == minutes, "\(words)")
    }
    // With no end in his words, the model's minutes stay.
    let out = reduce([add(NewThing(title: "Sinema", kind: .fixed, when: .time(day("2026-11-28"), time("13:00")), minutes: 90), when: "13'ten sonra")])
    #expect(out.state.things.first?.minutes == 90)
}

@Test(arguments: ["on buçuğa kadar", "until 10:30 pm"])
func anEndAloneIsNeverTheStartOfAnEntry(_ words: String) {
    // "Until 10:30" says when it ends, not when it starts: nothing is placed and the words count as not settling a time.
    let out = reduce([add(NewThing(title: "Sinema", kind: .fixed, when: .time(day("2026-11-28"), time("22:30"))), when: words)])
    #expect(out.state.things.isEmpty)
    #expect(out.questions == [DateQuestion(op: 0, field: .when, phrase: words, candidates: [])])
}

@Test func resolvedDeadlineWordsInMixedSpeech() {
    let out = reduce([add(NewThing(title: "Lab report"), deadline: "Friday'e kadar 5 pm")])
    #expect(out.state.things[0].deadline == Deadline(day: day("2026-12-04"), time: time("17:00")))
}

@Test func ambiguousWordsAskAndKeepTheRest() {
    let out = reduce([add(NewThing(title: "Lab report", deadline: Deadline(day: day("2026-12-01"))), deadline: "haftaya salı"),
                      Op(.add(NewThing(title: "Süt al")))])
    #expect(out.state.things.map(\.title) == ["Lab report", "Süt al"])
    #expect(out.state.things[0].deadline == nil)  // even though the model's value is one of the candidates
    #expect(out.questions == [DateQuestion(op: 0, field: .deadline, phrase: "haftaya salı",
                                           candidates: [Moment(day("2026-12-01")), Moment(day("2026-12-08"))])])
}

@Test func unknownWordsFallBackToAPlausibleModelValue() {
    let out = reduce([add(NewThing(title: "Kira", deadline: Deadline(day: day("2026-12-31"))), deadline: "ayın son günü")])
    #expect(out.state.things[0].deadline == Deadline(day: day("2026-12-31")))
    #expect(out.questions.isEmpty)
}

@Test(arguments: ["2026-11-01", "2028-06-01"])
func unknownWordsWithAnImplausibleValueAskForThatFieldOnly(_ given: String) {
    let out = reduce([add(NewThing(title: "Kira", deadline: Deadline(day: day(given))), deadline: "ayın son günü"),
                      Op(.add(NewThing(title: "Süt al")))])
    #expect(out.rejected.isEmpty)
    #expect(out.state.things.count == 2)
    #expect(out.state.things[0].deadline == nil)
    #expect(out.questions == [DateQuestion(op: 0, field: .deadline, phrase: "ayın son günü", candidates: [])])
}

@Test func unknownWordsWithNoValueAsk() {
    let out = reduce([add(NewThing(title: "Kuaför"), when: "bayramdan önce")])
    #expect(out.state.things[0].when == When.none)
    #expect(out.questions.map(\.field) == [.when])
}

@Test func undatedWordsClearTheField() {
    let out = reduce([add(NewThing(title: "Pasaport", when: .day(day("2026-12-01"), part: nil)), when: "bir ara")])
    #expect(out.state.things[0].when == When.none)
}

@Test func aMoveThatCannotBeSettledIsNotAppliedButAsked() {
    let s = OffloadState(things: [Thing(id: "t1", title: "Duş", when: .day(saturday.day, part: nil)),
                                  Thing(id: "t2", title: "Masa", when: .day(saturday.day, part: nil))])
    let out = reduce([Op(.move("t1", .none), said: [.when: "haftaya salı"]), Op(.close("t2"))], s)
    #expect(out.state["t1"] == s["t1"])
    #expect(out.state["t2"]!.state == .done)
    #expect(out.questions.count == 1 && out.questions[0].candidates.count == 2)
    let resolved = reduce([Op(.move("t1", .none), said: [.when: "Monday 9 am"])], s)
    #expect(resolved.state["t1"]!.when == .time(day("2026-11-30"), time("09:00")))
}

@Test func aFixedEntryWithoutAResolvableTimeIsNotAdded() {
    let out = reduce([add(NewThing(title: "Toplantı", kind: .fixed), when: "haftaya salı 10'da")])
    #expect(out.state.things.isEmpty)
    #expect(out.rejected.isEmpty)
    #expect(out.questions.count == 1)
}

@Test func editDeadlineByWords() {
    let s = OffloadState(things: [Thing(id: "t1", title: "Rapor", deadline: Deadline(day: day("2026-12-10")))])
    #expect(reduce([Op(.edit("t1", ThingPatch()), said: [.deadline: "cumaya kadar"])], s).state["t1"]!.deadline == Deadline(day: day("2026-12-04")))
    #expect(reduce([Op(.edit("t1", ThingPatch()), said: [.deadline: "bir ara"])], s).state["t1"]!.deadline == nil)
    // Not understood and no value: the deadline stays as it was.
    let kept = reduce([Op(.edit("t1", ThingPatch(title: "Rapor 2")), said: [.deadline: "sonra bakarız"])], s)
    #expect(kept.state["t1"]!.deadline == Deadline(day: day("2026-12-10")))
    #expect(kept.state["t1"]!.title == "Rapor 2")
}

@Test func weekWords() {
    // A deadline "next week" is the end of that week; a day "next week" needs the model's day inside it.
    #expect(reduce([add(NewThing(title: "A"), deadline: "next week")]).state.things[0].deadline == Deadline(day: day("2026-12-06")))
    #expect(reduce([add(NewThing(title: "B", when: .day(day("2026-12-02"), part: nil)), when: "haftaya")]).state.things[0].schedule
        == .day(day("2026-12-02"), part: nil))
    #expect(reduce([add(NewThing(title: "C", when: .day(day("2026-12-20"), part: nil)), when: "haftaya")]).questions.count == 1)
}

@Test func theLanguageIsInjected() {
    let english = Reducer.reduce(OffloadState(), [add(NewThing(title: "A"), when: "yarın")], now: saturday, dates: TableDateResolver(.english))
    #expect(english.questions.count == 1)
    let turkish = Reducer.reduce(OffloadState(), [add(NewThing(title: "A"), when: "yarın")], now: saturday, dates: TableDateResolver(.turkish))
    #expect(turkish.state.things[0].schedule == .day(day("2026-11-29"), part: nil))
}

@Test func wordsTravelOnTheWire() throws {
    let o = try op(#"{"op":"move","id":"t1","when_said":"Friday akşam"}"#)
    #expect(o.said == [.when: "Friday akşam"])
    #expect(o.action == .move("t1", .none))
    #expect(try Op(json: o.json) == o)
    let a = try op(#"{"op":"add","title":"Fizik","kind":"fixed","when_said":"her salı 10'da","weekly":"tue","time":"10:00"}"#)
    // "her salı" is in no table: the model's weekly value is used.
    #expect(reduce([a]).state.things[0].when == .weekly(.tue, time("10:00")))
    #expect(throws: DecodeError.self) { try op(#"{"op":"close","id":"t1","when_said":"yarın"}"#) }
}
