import Foundation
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
    /// Eren's two-pile sign (LEDGER T80 #3, D70#5): with exactly two things the front mark stays large and the second sits
    /// diagonally up-right behind it, both whole; the pair's box (31 × 33 in the 48 × 34 sign) is centred both ways.
    /// Top-left corners of the front (groupPile0, 21 pt) and the back (groupPile1, 18 pt) marks in the sign.
    static let pairFront = CGPoint(x: 9, y: 13)
    static let pairBack = CGPoint(x: 22, y: 1)
    /// T76 #4 (lead ruling 2026-11-30): the gap between the bot's sideways line and the resting bot.
    static let lineToBot: CGFloat = 8
    /// D51 #11, D53 #7: the bot's line (with "Geri al") leaves by itself after this long in view (s); its clock waits
    /// while a finger is on the line or a tour runs.
    static let lineLife = 8.0
    /// D51 #12 (the Thursday moon looked off-centre): how far each mark moves from its drawn place toward having its
    /// area centroid at the centre (1 = all the way). Shifts at 1, in pt at the 25 pt mark: Resmi (moon) 3.5 right
    /// 2.9 up, İş (drop) 2.2 up, Kendim 1.4 up, Okul 0.8 up, Ev 0.4 up, Sosyal 0.3 up.
    static let markCentroidPull = 1.0

    /// D64 #5 / A68-02: the light answering him (lead 2026-11-30, POOL "light reacts to voice, touch"): calm, never flickering.
    /// The bot at rest (ROUTE queue 16, ios/reports/rest_rig.md "Proposal"): a float, a breath that squashes,
    /// a livelier gaze that comes back to the centre, a rare look aside, a shadow that answers the float. No size
    /// change; under Reduce Motion none of it (the blink stays).
    enum RestLife {
        /// Breath: bob (viewBox units of 100) and squash share at the breath's peak (sx gets 0.75 of it).
        static let bob = 0.8, squash = 0.018, squashX = 0.75
        /// Float: hover height (units) ± share, on slow noise of about this period (s).
        static let hover = 3.0, hoverVary = 0.4, hoverPeriod = 5.0
        /// Shadow: 1 − this × the hover's share of its highest (higher = smaller and lighter).
        static let shadowGive = 0.15
        /// Gaze: a saccade every few seconds within ± this range, a share of them back to the centre, eased at this rate (/s).
        static let saccadeEvery = 1.4...3.4, saccadeX = 0.7, saccadeY = 0.45, backToCentre = 0.3, gazeEase = 8.0
        /// A rare idle: a look to one side and back.
        static let lookEvery = 25.0...45.0, lookFor = 1.2, lookX = 0.9
        /// The gap between the two blinks of a double one (s).
        static let doubleBlinkGap = 0.2
    }

    enum Light {
        /// The input level: a buffer's RMS in dB, from this floor over this span to 0…1.
        static let voiceFloorDB = -55.0
        static let voiceSpanDB = 40.0
        /// Smoothing of the level (s): slow both ways, slower down, so speech swells the light without flicker.
        /// T91 #7 / §67: a fast envelope, so the light rises with his voice and falls as soon as it falls (was 0.18 /
        /// 0.6 s: the light lingered ~1.8 s after he stopped). Time constants in seconds; smooth, never gated.
        static let levelRise = 0.05
        static let levelFall = 0.22
        /// uListen while listening = listen × strength × (floor + (1 − floor) × level): silence keeps the listening
        /// light, his voice adds to it. T87 #6: 0.6 → 0.3, so his voice, not the mere listening, is what one sees.
        static let listenFloor = 0.3
        /// The listen and think states ease as the prototype's (core.js: dt / .35, dt / .6).
        static let listenEase = 0.35
        static let thinkEase = 0.6
        /// A touch gathers the light like a settle (Tokens.Background.Settle: same rise, decay, radius) but softly:
        /// this gain instead of the settle's 0.9 (at 0.9 a tap tore a dark hole with a bright rim).
        static let touchGain: Float = 0.3
        /// D64 #5 / T87 #6: how strongly listening and his voice swell the light (the shader's uListen is multiplied
        /// by it). He had not noticed it at 1; tunable in Settings › Geliştirici (stored under `voiceStrengthKey`).
        static let voiceStrength: Double = 2.5
        static let voiceStrengthKey = "light.voiceStrength"
        static var voiceStrengthNow: Double { UserDefaults.standard.object(forKey: voiceStrengthKey) as? Double ?? voiceStrength }
    }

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
        /// T97 #2: how long a visit waits for a just-placed thing to be laid out and report its frame (s).
        static let frameWait = 0.6
    }

    /// T87 #1 / §65: settings in the app's own parts. Rows, boxes, type and colours are tokens (the open group's box
    /// and pieces, the home's roles, ctl / ctlKeyOn); these are the few spacings and control sizes with no token.
    enum Settings {
        /// The bar's distance below the safe area's top, the title's distance below the bar.
        static let barTop: CGFloat = 8
        static let titleTop: CGFloat = 12
        /// Between the title and a block, and between blocks of one page; between a group and its note.
        static let blockGap: CGFloat = 20
        static let noteGap: CGFloat = 10
        /// A small clay pill (choices, the examples' answers).
        static let chip: CGFloat = 32
        /// Our switch: the groove and the knob's inset in it.
        static let switchSize = CGSize(width: 52, height: 32)
        static let switchInset: CGFloat = 3
        /// The examples while the switch is off (§87: 0.4 → 0.6, so their hours read 3 to 1).
        static let dimmed: Double = 0.6
        /// "Silmek için basılı tut" (s).
        static let holdToErase: Double = 1.5
    }

    /// T90: the empty home's clock (sketches/empty/index.html).
    enum EmptyHome {
        /// The clock's letter spacing (em), as the study's.
        static let clockTracking: CGFloat = -0.02
    }

    /// T87 #2–3 / §65: the world picker inside the home (no prototype numbers for its one control).
    enum Picker {
        /// A drag this long decides its axis (sideways: the world; vertical: the scroll).
        static let slop: CGFloat = 10
        /// The world dots' diameter and gap.
        static let dot: CGFloat = 6
        /// The fullness track's length inside the pill, its groove's thickness and the thumb's diameter.
        static let track: CGFloat = 132
        static let groove: CGFloat = 4
        static let thumb: CGFloat = 26
        /// §66: the fullness by a vertical drag: this share of the screen's height runs it from empty to full.
        static let fullnessSpan: CGFloat = 0.6
        /// §67: the step button's move to the next named stop (s).
        static let stepFor: Double = 0.45
        /// §66: the opening nudge toward the neighbour (share of a full swipe), when it starts and how long it holds
        /// (s); after the first swipe, the fullness nudge (up and back).
        static let nudge: Double = 0.18
        static let nudgeAfter: Double = 0.6
        static let nudgeHold: Double = 0.45
        static let nudgeFullness: Double = 0.1
        /// How long the world's name shows after a change (s).
        static let nameFor: Double = 1.4
        /// The working bot's centre while the picker is open: this share of the home's height from the top.
        static let botTop: CGFloat = 0.13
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
