import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

private let t0 = date("2026-11-28", "12:40")
private func later(_ s: TimeInterval) -> Date { t0.addingTimeInterval(s) }

private let addLaundry = #"{"ops":[{"op":"add","title":"Çamaşırları as","area":"home","day":"2026-11-28"},{"op":"say","text":"Çamaşırları ekledim."}]}"#

private func call(_ effects: [Session.Effect]) -> Session.Call? {
    for e in effects { if case .interpret(let c) = e { return c } }
    return nil
}

/// Starts listening, streams two partials, finishes, and returns the call it asked for.
private func speak(_ s: inout Session, _ words: String, at: Date = t0) -> Session.Call? {
    #expect(s.handle(.startListening(voice: true), at: at) == [.startSpeech])
    _ = s.handle(.words(String(words.prefix(5))), at: at)
    #expect(s.phase == .listening(words: String(words.prefix(5))))
    _ = s.handle(.words(words), at: at)
    return call(s.handle(.finish(words), at: at))
}

@Test func happyPathIdleListeningThinkingPlacingIdle() throws {
    var s = Session()
    #expect(s.phase == .idle)
    let c = try #require(speak(&s, "çamaşırları asmam lazım"))
    #expect(s.phase == .thinking(words: "çamaşırları asmam lazım"))
    #expect(s.queue.waiting.map(\.text) == ["çamaşırları asmam lazım"], "held before the call")
    #expect(c.now == saturday && c.transcript == "çamaşırları asmam lazım")

    let effects = s.handle(.interpreted(token: c.token, Interpreter.parse(message(addLaundry))), at: later(2))
    #expect(effects.contains(.persist))
    #expect(effects.contains(.settle(token: c.token, after: Session.placingSeconds)))
    #expect(s.phase == .placing(.init(token: c.token, added: ["n1"], changed: [])))
    #expect(s.line == .said("Çamaşırları ekledim."))
    #expect(s.state.things.map(\.title) == ["Çamaşırları as"])
    #expect(s.state.things[0].source == "çamaşırları asmam lazım")
    #expect(s.queue.isEmpty)
    #expect(s.canUndo)
    #expect(s.usage.calls == 1 && s.usage.totalCostUSD > 0)

    _ = s.handle(.settled(token: c.token + 99), at: later(3))
    #expect(s.phase != .idle, "a stale settle is ignored")
    _ = s.handle(.settled(token: c.token), at: later(5))
    #expect(s.phase == .idle)
}

@Test func undoRestoresTheStateBeforeTheLastPlacing() throws {
    var s = Session()
    let c = try #require(speak(&s, "çamaşır"))
    _ = s.handle(.interpreted(token: c.token, Interpreter.parse(message(addLaundry))), at: t0)
    #expect(s.handle(.undo, at: t0) == [.persist])
    #expect(s.state.things.isEmpty)
    #expect(s.state.nextNumber == 1)
    #expect(s.line == .undone)
    #expect(s.phase == .idle)
    #expect(!s.canUndo)
    #expect(s.handle(.undo, at: t0).isEmpty)
}

@Test func offlineHoldsTheWordsAndPlacesThemLater() throws {
    var s = Session()
    let c = try #require(speak(&s, "yarın bankaya gideceğim"))
    _ = s.handle(.interpreted(token: c.token, InterpretResult(.failure(.offline))), at: later(1))
    #expect(s.phase == .held(words: "yarın bankaya gideceğim", reason: .offline))
    #expect(s.line == .failure(.offline))
    #expect(s.queue.waiting.count == 1 && s.queue.waiting[0].attempts == 1)
    #expect(s.inFlight == nil)

    _ = s.handle(.dismiss, at: later(2))
    #expect(s.phase == .idle)

    // The next day the network is back: the call uses the time it was said, so "yarın" stays Sunday.
    let next = date("2026-11-29", "08:00")
    let retry = try #require(call(s.handle(.retryHeld, at: next)))
    #expect(retry.now == saturday)
    #expect(retry.transcript == "yarın bankaya gideceğim")
    let ok = #"{"ops":[{"op":"add","title":"Bankaya git","area":"official","day":"2026-11-29"},{"op":"say","text":"Bankayı yarına yazdım."}]}"#
    _ = s.handle(.interpreted(token: retry.token, Interpreter.parse(message(ok))), at: next)
    #expect(s.queue.isEmpty)
    #expect(s.state.things.first?.schedule == .day(day("2026-11-29"), part: nil))
    #expect(s.phase == .idle, "a background placing does not take over the screen")
    #expect(s.line == .said("Bankayı yarına yazdım."))
}

@Test(arguments: [InterpretFailure.noKey, .keyRejected, .timeout, .spendLimit, .overloaded, .rateLimited(retryAfter: 3), .server(status: 500)])
func holdFailuresKeepTheWords(_ f: InterpretFailure) throws {
    var s = Session()
    let c = try #require(speak(&s, "annemi ara"))
    _ = s.handle(.interpreted(token: c.token, InterpretResult(.failure(f))), at: t0)
    #expect(s.phase == .held(words: "annemi ara", reason: f))
    #expect(s.queue.waiting.map(\.text) == ["annemi ara"])
}

@Test(arguments: [InterpretFailure.refusal, .truncated, .malformed("x"), .badRequest(status: 400, type: nil)])
func stageFailuresKeepTheWordsOnTheStage(_ f: InterpretFailure) throws {
    var s = Session()
    let c = try #require(speak(&s, "şey"))
    _ = s.handle(.interpreted(token: c.token, InterpretResult(.failure(f), usage: Usage(input: 10, output: 5))), at: t0)
    #expect(s.phase == .notPlaced(words: "şey", reason: f))
    #expect(s.line == .failure(f))
    #expect(s.queue.isEmpty && s.queue.setAside.map(\.text) == ["şey"], "set aside, never silently lost")
    #expect(s.usage.calls == 1, "a refused or cut-off answer is still billed and logged")
    // He can edit the words and send them again from the stage.
    let again = try #require(call(s.handle(.finish("şey, annemi ara"), at: later(5))))
    #expect(again.transcript == "şey, annemi ara")
}

@Test func unclearAsksAndTheAnswerGoesBackWithTheWords() throws {
    var s = Session(Snapshot(state: try sampleState()))
    let c = try #require(speak(&s, "onu bitirdim"))
    let ask = #"{"ops":[{"op":"unclear","question":"Hangisi?","choices":["Çamaşırları as","Annemi ara"]},{"op":"say","text":"Hangisini bitirdin?"}]}"#
    _ = s.handle(.interpreted(token: c.token, Interpreter.parse(message(ask))), at: t0)
    #expect(s.phase == .unclear(words: "onu bitirdim", question: "Hangisi?", choices: ["Çamaşırları as", "Annemi ara"]))
    #expect(s.line == .unclear(question: "Hangisi?"))
    #expect(s.queue.isEmpty)
    let follow = try #require(call(s.handle(.answer("Çamaşırları as"), at: later(3))))
    #expect(follow.transcript == "onu bitirdim\n(Hangisi?: Çamaşırları as)")
    #expect(s.phase == .thinking(words: "onu bitirdim\n(Hangisi?: Çamaşırları as)"))
}

@Test func emptyOpsWithASayIsAPlacingWithNothingToUndo() throws {
    var s = Session()
    let c = try #require(speak(&s, "bu dönem çok yoruldum"))
    _ = s.handle(.interpreted(token: c.token, Interpreter.parse(message(#"{"ops":[{"op":"say","text":"Duydum."}]}"#))), at: t0)
    #expect(s.line == .said("Duydum."))
    #expect(!s.canUndo)
    guard case .placing = s.phase else { Issue.record("\(s.phase)"); return }
}

@Test func aSayWithAnExclamationMarkFallsBackToATemplate() throws {
    var s = Session()
    let c = try #require(speak(&s, "çamaşır"))
    let loud = #"{"ops":[{"op":"add","title":"Çamaşırları as"},{"op":"say","text":"Harika, ekledim!"}]}"#
    _ = s.handle(.interpreted(token: c.token, Interpreter.parse(message(loud))), at: t0)
    #expect(s.line == .placed(.addedOne))
}

@Test func silenceAndCancel() {
    var s = Session()
    _ = s.handle(.startListening(voice: true), at: t0)
    #expect(s.handle(.finish("   "), at: t0) == [.stopSpeech])
    #expect(s.phase == .idle && s.line == .nothingHeard && s.queue.isEmpty)

    _ = s.handle(.startListening(voice: true), at: t0)
    #expect(s.handle(.cancel, at: t0) == [.stopSpeech])
    #expect(s.phase == .idle)

    #expect(s.handle(.startListening(voice: false), at: t0).isEmpty, "the typed path starts no speech")
    #expect(s.phase == .listening(words: ""))
}

@Test func cancelWhileThinkingStillPlacesQuietly() throws {
    var s = Session()
    let c = try #require(speak(&s, "çamaşır"))
    _ = s.handle(.cancel, at: t0)
    #expect(s.phase == .idle)
    _ = s.handle(.interpreted(token: c.token, Interpreter.parse(message(addLaundry))), at: t0)
    #expect(s.phase == .idle)
    #expect(s.state.things.count == 1)
}

@Test func staleAnswersAreIgnoredAndCallsRunOneAtATime() throws {
    var s = Session()
    let first = try #require(speak(&s, "bir"))
    _ = s.handle(.interpreted(token: first.token, InterpretResult(.failure(.offline))), at: t0)
    // A second utterance while the first is held: the oldest goes first.
    let c = try #require(speak(&s, "iki", at: later(10)))
    #expect(c.transcript == "bir")
    #expect(s.handle(.interpreted(token: first.token, Interpreter.parse(message(addLaundry))), at: t0).isEmpty, "stale token")
    let effects = s.handle(.interpreted(token: c.token, Interpreter.parse(message(#"{"ops":[{"op":"say","text":"Duydum."}]}"#))), at: later(11))
    let next = try #require(call(effects), "the next held transcript follows at once")
    #expect(next.transcript == "iki")
    #expect(s.phase == .thinking(words: "iki"))
    _ = s.handle(.interpreted(token: next.token, Interpreter.parse(message(addLaundry))), at: later(12))
    guard case .placing = s.phase else { Issue.record("\(s.phase)"); return }
    #expect(s.queue.isEmpty)
}

@Test func popChoicesApplyThroughTheReducerWithUndo() throws {
    var s = Session(Snapshot(state: try sampleState()))
    #expect(s.handle(.choose("n1", .close("n1")), at: t0) == [.persist])
    #expect(s.state["n1"]?.state == .done)
    #expect(s.line == .placed(.closed))
    _ = s.handle(.undo, at: t0)
    #expect(s.state["n1"]?.state == .open)
    #expect(s.handle(.choose("n1", .notToday("n4")), at: t0).isEmpty, "a choice for another id is refused")
    #expect(s.handle(.choose("n2", .close("n2")), at: t0).isEmpty, "a fixed entry is not ticked")
}

@Test func appearingSettlesWorksAndRetries() throws {
    var s = Session(Snapshot(state: try sampleState()))
    _ = s.queue
    let effects = s.handle(.appeared, at: date("2026-11-30", "09:00"))
    #expect(effects == [.persist])
    #expect(s.state["n4"]?.work?.share(on: day("2026-11-30")) != nil)
}

@Test func eraseAllForgetsEverything() throws {
    var s = Session(Snapshot(state: try sampleState()))
    _ = speak(&s, "x")
    #expect(s.handle(.eraseAll, at: t0) == [.erase])
    #expect(s.snapshot == Snapshot())
    #expect(s.phase == .idle && s.inFlight == nil)
}

@Test func snapshotRoundTripsThroughTheSession() throws {
    var s = Session()
    _ = speak(&s, "x")
    let restored = Session(s.snapshot)
    #expect(restored.queue == s.queue)
    #expect(restored.phase == .idle, "a relaunch starts idle; held words are retried on appear")
}
