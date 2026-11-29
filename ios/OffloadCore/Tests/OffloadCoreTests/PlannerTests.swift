import Testing
@testable import OffloadCore

private let d0 = day("2026-11-28")
private func days(_ n: Int) -> [Day] { (0..<n).map { d0.adding(days: $0) } }
private func caps(_ v: [Double]) -> [Day: Double] { Dictionary(uniqueKeysWithValues: zip(days(v.count), v)) }
private func shares(_ v: [Double]) -> [Day: Double] { caps(v).filter { $0.value > 0 } }

struct PlanCase: CustomTestStringConvertible, Sendable {
    let name: String
    let remaining: Double
    var granule = 0.5
    let capacity: [Double]
    var existing: [Double] = []
    let expect: [Double]
    var unplaced = 0.0
    var testDescription: String { name }
}

private let planCases: [PlanCase] = [
    .init(name: "20 h over 7 roomy days, earliest days take the extra", remaining: 20, capacity: [6, 6, 6, 6, 6, 6, 6],
          expect: [3, 3, 3, 3, 3, 2.5, 2.5]),
    .init(name: "busy days hold less", remaining: 6, capacity: [1, 1, 10], expect: [1, 1, 4]),
    .init(name: "does not fit: the rest is unplaced, no day over capacity", remaining: 10, capacity: [2, 2], expect: [2, 2], unplaced: 6),
    .init(name: "what is missing goes to the lightest day", remaining: 8, capacity: [6, 6, 6], existing: [3, 3, 0], expect: [3, 3, 2]),
    .init(name: "too much comes off the farthest day", remaining: 7, capacity: [6, 6, 6], existing: [3, 3, 3], expect: [3, 3, 1]),
    .init(name: "an existing share over capacity is cut back", remaining: 6, capacity: [1, 6], existing: [4, 2], expect: [1, 5]),
    .init(name: "a share outside the window is moved", remaining: 4, capacity: [0, 6, 6], existing: [4, 0, 0], expect: [0, 2, 2]),
    .init(name: "steps spread one per day", remaining: 3, granule: 1, capacity: [3, 3, 3, 3, 3], expect: [1, 1, 1, 0, 0]),
    .init(name: "nothing left", remaining: 0, capacity: [6, 6], expect: [0, 0]),
    .init(name: "no days", remaining: 5, capacity: [], expect: [], unplaced: 5),
]

@Test(arguments: planCases)
func plansShares(_ c: PlanCase) {
    let p = Planner.plan(remaining: c.remaining, granule: c.granule, window: days(c.capacity.count),
                         capacity: caps(c.capacity), existing: shares(c.existing))
    #expect(p.shares == shares(c.expect))
    #expect(p.unplaced == c.unplaced)
}

/// A small deterministic generator so the property runs are repeatable.
private struct LCG {
    var s: UInt64
    mutating func next(_ n: Int) -> Int {
        s = s &* 6364136223846793005 &+ 1442695040888963407
        return Int((s >> 33) % UInt64(n))
    }
}

@Test func plannerProperties() {
    var r = LCG(s: 42)
    for _ in 0..<300 {
        let n = r.next(8)
        let window = days(n)
        let capacity = caps((0..<n).map { _ in Double(r.next(13)) / 2 })
        let existing = shares((0..<n).map { _ in Double(r.next(9)) / 2 })
        let remaining = Double(r.next(60)) / 2
        let p = Planner.plan(remaining: remaining, granule: 0.5, window: window, capacity: capacity, existing: existing)
        // Sum of shares plus what did not fit is exactly what remains.
        #expect(p.total + p.unplaced == remaining)
        // Something is unplaced only when every day is full.
        if p.unplaced > 0 { #expect(window.allSatisfy { (p.shares[$0] ?? 0) == capacity[$0]! }) }
        for (d, v) in p.shares {
            #expect(v <= capacity[d]!)
            #expect(v >= 0.5)
            #expect(window.contains(d))
        }
        // Idempotent and deterministic.
        let again = Planner.plan(remaining: remaining, granule: 0.5, window: window, capacity: capacity, existing: p.shares)
        #expect(again == p)
        #expect(Planner.plan(remaining: remaining, granule: 0.5, window: window, capacity: capacity, existing: existing) == p)
    }
}
