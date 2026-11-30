import CoreGraphics

/// Native choices: values the prototype and the tokens do not give, chosen here and ruled by the lead (2026-11-30).
/// One place, each with the ledger item it answers. Not tokens; the theme does not change them.
enum NativeChoices {
    /// D64 #4 (Eren, asked twice): the bot 20 % larger than the prototype's 56 pt everywhere it rests.
    static let botGrow: CGFloat = 1.2
    /// D59 #20: the bot's travel progress at which it is in its pop slot and the talk begins.
    static let popArriveAt = 0.92
    /// D59 #20: the options start this long after the sentence (then MenuStep.delay(i) each).
    static let popMenuAfterSay = 0.14
    /// D59 #19: how far a stack's pieces' mask reaches past their frame sideways and below (only its top edge cuts).
    static let groupMaskSlack: CGFloat = 60

    /// D59 #21, the placing tour (lead's rulings (a), (b) and the two-line variation rule).
    enum Tour {
        /// (b) At a closed stack the bot stops at its title and opens it itself: the beat before it goes on.
        static let titleBeat = 0.12
        /// Rule 2: the dwell after a landing, seeded per thing in this range; the last thing a little longer.
        static let dwell: ClosedRange<Double> = 0.30...0.45
        static let dwellLastExtra = 0.10
        /// Guard: with more than `lateAfter` things, the later stops shorten (no title stop, this dwell).
        static let lateAfter = 3
        static let dwellLate = 0.20
        /// Rule 2: the bot glances toward its next target for this long at the start of a dwell.
        static let glance = 0.10
        /// Rule 1: each flight's bow is the prototype's times a seeded factor in this range.
        static let bowFactor: ClosedRange<Double> = 0.6...1.3
        /// Rule 1: the beside point shifts vertically by one of these (pt), never the same twice in a row.
        static let besideJitter: [CGFloat] = [-6, -3, 0, 3, 6]
        /// (a) While the home moves under it (a stack opening, a scroll), the flight re-aims at this rate.
        static let reaim = 1.0 / 30
    }
}

/// A small deterministic generator (SplitMix64), seeded per tour so a replay in tests flies the same way.
struct SeededRandom {
    private var s: UInt64
    init(_ text: String) {
        var h: UInt64 = 1469598103934665603   // FNV-1a: stable across launches (Swift's hashValue is not)
        for b in text.utf8 { h = (h ^ UInt64(b)) &* 1099511628211 }
        s = h
    }
    mutating func next() -> Double {
        s &+= 0x9E3779B97F4A7C15
        var z = s
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return Double((z ^ (z >> 31)) >> 11) / Double(1 << 53)
    }
    mutating func `in`(_ r: ClosedRange<Double>) -> Double { r.lowerBound + (r.upperBound - r.lowerBound) * next() }
}
