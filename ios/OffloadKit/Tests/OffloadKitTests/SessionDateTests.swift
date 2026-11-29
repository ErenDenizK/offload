import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

/// Date words through the whole session: resolved, ambiguous (asked with candidates), unknown
/// (the model's value if plausible, else asked for that field only), all in one utterance.
private let t0 = date("2026-11-28", "12:40")

private let words = "yarın akşam 7'de annemi ara, lab report deadline'ı haftaya salı, kirayı da ayın son günü öde"

/// The model's answer: a wrong value beside clear words (code wins), an ambiguous deadline, and
/// words in no table with a value a year and more away (implausible).
private let answer = #"""
{"ops":[
 {"op":"add","title":"Annemi ara","area":"social","day":"2026-11-30","time":"19:00","when_said":"yarın akşam 7'de"},
 {"op":"add","title":"Lab report","area":"school","deadline":"2026-12-01","deadline_said":"deadline'ı haftaya salı"},
 {"op":"add","title":"Kira öde","area":"official","deadline":"2028-03-31","deadline_said":"ayın son günü"},
 {"op":"say","text":"Üç şey tuttum."}]}
"""#

private func call(_ effects: [Session.Effect]) -> Session.Call? {
    for e in effects { if case .interpret(let c) = e { return c } }
    return nil
}

private func say(_ s: inout Session, _ text: String, _ json: String, at: Date = t0) throws -> Session.Call {
    _ = s.handle(.startListening(voice: true), at: at)
    let c = try #require(call(s.handle(.finish(text), at: at)))
    _ = s.handle(.interpreted(token: c.token, Interpreter.parse(message(json))), at: at)
    return c
}

private func currentAsk(_ s: Session) -> Session.DateAsk? {
    if case .dateQuestion(_, let a) = s.phase { return a }
    return nil
}

@Test func oneUtteranceWithAClearAnAmbiguousAndAnUnknownDate() throws {
    var s = Session()
    let c = try say(&s, words, answer)
    // Everything is placed at once; only the two unsettled fields wait.
    #expect(s.state.things.map(\.title) == ["Annemi ara", "Lab report", "Kira öde"])
    #expect(s.state.things[0].when == .time(day("2026-11-29"), time("19:00")))  // the words won over 11-30
    #expect(s.state.things[1].deadline == nil && s.state.things[2].deadline == nil)
    #expect(s.line == .said("Üç şey tuttum."))
    #expect(s.queue.isEmpty)

    // 1. Ambiguous: two candidates, chosen by touch.
    let first = try #require(currentAsk(s))
    #expect(first == .init(field: .deadline, phrase: "deadline'ı haftaya salı",
                           candidates: [Moment(day("2026-12-01")), Moment(day("2026-12-08"))], target: .thing("n2")))
    if case .dateQuestion(let w, _) = s.phase { #expect(w == words) }
    #expect(s.handle(.pickDate(Moment(day("2026-12-08"))), at: t0) == [.persist])
    #expect(s.state["n2"]!.deadline == Deadline(day: day("2026-12-08")))

    // 2. Unknown words, implausible value: asked for that field only, no candidates; answered by voice.
    let second = try #require(currentAsk(s))
    #expect(second == .init(field: .deadline, phrase: "ayın son günü", candidates: [], target: .thing("n3")))
    #expect(s.handle(.startListening(voice: true), at: t0) == [.startSpeech])
    let effects = s.handle(.finish("30 Kasım"), at: t0)
    #expect(s.state["n3"]!.deadline == Deadline(day: day("2026-11-30")))

    // Then the placing tour that waited for the questions.
    #expect(s.phase == .placing(.init(token: c.token, added: ["n1", "n2", "n3"], changed: [])))
    #expect(effects.contains(.settle(token: c.token, after: Session.placingSeconds)))

    // Undo covers the whole utterance, answers included, and leaves the state exactly as before.
    #expect(s.handle(.undo, at: t0) == [.persist])
    #expect(s.state == OffloadState())
    #expect(s.phase == .idle)
}

@Test func anUnknownPhraseWithAPlausibleValueIsPlacedWithoutAQuestion() throws {
    var s = Session()
    let json = #"{"ops":[{"op":"add","title":"Kira öde","deadline":"2026-11-30","deadline_said":"ayın son günü"},{"op":"say","text":"Kirayı tuttum."}]}"#
    let c = try say(&s, "kirayı ayın son günü öde", json)
    #expect(s.state.things[0].deadline == Deadline(day: day("2026-11-30")))
    #expect(s.phase == .placing(.init(token: c.token, added: ["n1"], changed: [])))
}

@Test func spokenAnswersGoThroughTheSameResolver() throws {
    var s = Session()
    _ = try say(&s, words, answer)
    // Not a date at all: the question stays.
    _ = s.handle(.startListening(voice: false), at: t0)
    _ = s.handle(.finish("bilmiyorum ki"), at: t0)
    #expect(currentAsk(s)?.phrase == "deadline'ı haftaya salı")
    // Mixed words that pick one of the offered days.
    _ = s.handle(.startListening(voice: false), at: t0)
    _ = s.handle(.finish("next week's Tuesday, 8 December"), at: t0)
    #expect(s.state["n2"]!.deadline == Deadline(day: day("2026-12-08")))
    // "bir ara" leaves the field empty on purpose; so does dismissing.
    _ = s.handle(.startListening(voice: false), at: t0)
    _ = s.handle(.finish("bir ara"), at: t0)
    #expect(s.state["n3"]!.deadline == nil)
    #expect(currentAsk(s) == nil)
}

@Test func anAmbiguousAnswerNarrowsTheQuestion() throws {
    var s = Session()
    _ = try say(&s, words, answer)
    _ = s.handle(.dismiss, at: t0)  // leave the lab report without a deadline
    #expect(s.state["n2"]!.deadline == nil)
    _ = s.handle(.startListening(voice: false), at: t0)
    _ = s.handle(.finish("salı 10'da"), at: t0)
    #expect(currentAsk(s)?.candidates == [Moment(day("2026-12-01"), time: time("10:00")), Moment(day("2026-12-01"), time: time("22:00"))])
    _ = s.handle(.pickDate(Moment(day("2026-12-01"), time: time("22:00"))), at: t0)
    #expect(s.state["n3"]!.deadline == Deadline(day: day("2026-12-01"), time: time("22:00")))
    // Cancelling an answer goes back to the question rather than losing it.
    var s2 = Session()
    _ = try say(&s2, words, answer)
    _ = s2.handle(.startListening(voice: true), at: t0)
    _ = s2.handle(.cancel, at: t0)
    #expect(currentAsk(s2)?.phrase == "deadline'ı haftaya salı")
}

@Test func aMoveThatWaitsAndAFixedEntryThatWaits() throws {
    var s = Session()
    _ = try say(&s, "duş", #"{"ops":[{"op":"add","title":"Duş al","day":"2026-11-28"},{"op":"say","text":"Duşu ekledim."}]}"#)
    _ = s.handle(.settled(token: 1), at: t0)
    let json = #"{"ops":[{"op":"move","id":"n1","day":"2026-12-01","when_said":"haftaya salı"},{"op":"add","title":"Toplantı","kind":"fixed","day":"2026-12-01","time":"10:00","when_said":"haftaya salı 10'da"},{"op":"say","text":"Taşıdım."}]}"#
    let c = try say(&s, "duşu haftaya salıya al, haftaya salı 10'da toplantı var", json)
    #expect(s.state.things.map(\.title) == ["Duş al"])  // nothing guessed yet
    #expect(currentAsk(s)?.target == .thing("n1"))
    _ = s.handle(.pickDate(Moment(day("2026-12-08"))), at: t0)
    #expect(s.state["n1"]!.schedule == .day(day("2026-12-08"), part: nil))
    guard case .add? = currentAsk(s)?.target else { Issue.record("expected the fixed entry"); return }
    #expect(currentAsk(s)?.candidates.count == 4)
    // A day without a clock time cannot make a fixed entry: the question stays.
    _ = s.handle(.pickDate(Moment(day("2026-12-01"))), at: t0)
    #expect(currentAsk(s) != nil)
    _ = s.handle(.pickDate(Moment(day("2026-12-01"), time: time("10:00"))), at: t0)
    #expect(s.state.things.last?.when == .time(day("2026-12-01"), time("10:00")))
    #expect(s.state.things.last?.kind == .fixed)
    #expect(s.phase == .placing(.init(token: c.token, added: ["n2"], changed: ["n1"])))
    _ = s.handle(.undo, at: t0)
    #expect(s.state.things.map(\.title) == ["Duş al"])
    #expect(s.state["n1"]!.schedule == .day(day("2026-11-28"), part: nil))
}

@Test func anOfflineReplayOfTheSameUtteranceChangesNothing() throws {
    // First the utterance is held offline, then placed when the network comes back; its questions
    // are asked once the stage is free.
    var s = Session()
    _ = s.handle(.startListening(voice: true), at: t0)
    let first = try #require(call(s.handle(.finish(words), at: t0)))
    _ = s.handle(.interpreted(token: first.token, InterpretResult(.failure(.offline))), at: t0)
    #expect(s.queue.waiting.count == 1)
    _ = s.handle(.dismiss, at: t0)
    let retry = try #require(call(s.handle(.retryHeld, at: t0)))
    _ = s.handle(.interpreted(token: retry.token, Interpreter.parse(message(answer))), at: t0)
    #expect(s.state.things.count == 3)
    #expect(currentAsk(s)?.phrase == "deadline'ı haftaya salı")
    let placed = s.state

    // The app closed before the queue was saved: the same words come back with the same held id.
    var queue = OfflineQueue()
    queue.hold(words, at: t0)
    var again = Session(Snapshot(state: placed, queue: queue))
    let replay = try #require(call(again.handle(.appeared, at: t0)))
    #expect(replay.heldID == retry.heldID)
    _ = again.handle(.interpreted(token: replay.token, Interpreter.parse(message(answer))), at: t0)
    #expect(again.state == Reducer.settle(placed, now: saturday))
    #expect(again.state.things.count == 3)
    #expect(again.queue.isEmpty)
    #expect(again.phase == .idle)
    #expect(!again.canUndo)
}
