import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

private func state(_ ops: [Action], at n: Now = saturday) -> OffloadState {
    let out = Reducer.reduce(OffloadState(), ops.map { Op($0) }, now: n)
    #expect(out.rejected.isEmpty, "\(out.rejected)")
    return out.state
}

private let today = day("2026-11-28")

/// A fixed entry from 13:00 to 22:30 leaves under an hour free; four small things do not fit.
private func fullDay() -> OffloadState {
    state([.add(NewThing(title: "Prova", kind: .fixed, when: .time(today, time("13:00")), minutes: 570))]
          + ["Duş", "Masa", "Çamaşır", "Market"].map { .add(NewThing(title: $0, when: .day(today, part: nil))) })
}

@Test func aLightDayHasNoOffer() {
    let s = state([.add(NewThing(title: "Duş", when: .day(today, part: nil)))])
    #expect(Offers.first(s, now: saturday, lastSeen: nil) == nil)
    #expect(Offers.first(OffloadState(), now: saturday, lastSeen: nil) == nil)
}

@Test func aFullDayOffersToMoveOneThingWithAReadyDraft() throws {
    let offer = try #require(Offers.first(fullDay(), now: saturday, lastSeen: nil))
    #expect(offer.kind == .dayDoesNotFit(moving: "Market"))
    let draft = try #require(offer.draft)
    #expect(draft.ops.map(\.action) == [.notToday("n5")])
    #expect(draft.isClean)
}

@Test func aDeadlineThatDoesNotFitComesFirst() throws {
    let s = state([.add(NewThing(title: "Rapor", deadline: Deadline(day: today, time: time("20:00")), hours: 20))])
    let offer = try #require(Offers.first(s, now: saturday, lastSeen: nil))
    #expect(offer.kind == .deadlineDoesNotFit(title: "Rapor"))
    #expect(offer.draft == nil)
}

@Test func aDatePassedWhileAway() throws {
    let s = state([.add(NewThing(title: "Burs formu", deadline: Deadline(day: day("2026-11-27"))))], at: now("2026-11-25", "10:00"))
    let offer = try #require(Offers.first(s, now: saturday, lastSeen: now("2026-11-25", "10:00")))
    #expect(offer.kind == .passedWhileAway(title: "Burs formu"))
    // Seen since then: no offer.
    #expect(Offers.first(s, now: saturday, lastSeen: now("2026-11-28", "08:00")) == nil)
}

@Test func atNightTheOfferIsAboutTomorrow() throws {
    let tomorrow = day("2026-11-29")
    let s = state([.add(NewThing(title: "Prova", kind: .fixed, when: .time(tomorrow, time("08:30")), minutes: 840))]
                  + ["Duş", "Masa", "Çamaşır", "Market", "Kargo"].map { .add(NewThing(title: $0, when: .day(tomorrow, part: nil))) })
    let offer = try #require(Offers.first(s, now: now("2026-11-28", "22:30"), lastSeen: nil))
    #expect(offer.draft?.ops.map(\.action) == [.move("n6", .day(day("2026-11-30"), part: nil))])
}

@Test func theOfferShowsOnOpeningOnceADayAndAppliesOnYes() throws {
    let at = date("2026-11-28", "12:40")
    var s = Session(Snapshot(state: fullDay()))
    _ = s.handle(.appeared, at: at)
    guard case .proposal(let p) = s.phase else { Issue.record("\(s.phase)"); return }
    #expect(p.source == .offer(.dayDoesNotFit(moving: "Market")))
    _ = s.handle(.decline, at: at)
    _ = s.handle(.appeared, at: at.addingTimeInterval(600))
    #expect(s.phase == .idle, "declined today: not shown again today")
    // The next day it may come back (if still true); a yes applies it as one undoable utterance.
    var t = Session(Snapshot(state: fullDay()))
    _ = t.handle(.appeared, at: at)
    _ = t.handle(.accept, at: at)
    #expect(t.state["n5"]!.schedule == .day(day("2026-11-29"), part: nil))
    _ = t.handle(.undo, at: at)
    #expect(t.state == fullDay())
    // Remembered across launches.
    var u = Session(t.snapshot)
    _ = u.handle(.appeared, at: at.addingTimeInterval(60))
    #expect(u.phase == .idle)
}
