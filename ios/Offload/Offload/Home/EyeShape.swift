import SwiftUI

/// §99 (T133): the closed eye is drawn, never squeezed. Feeling: a closed eye reads as rest ("I'm here, resting"),
/// never as breakage; closed, it is still clearly an eye: a lid line with weight and round ends.
///
/// One eye path of four cubics whose points move with the closure k (0 open … 1 closed) through three drawn keys
/// (open, half, closed), piecewise linear in k, so the shape morphs and never swaps drawings. The open key is the
/// exact round 7 ellipse: the open eye is as before. Numbers: sketches/bot_reactions/NOTES.md "Eyes" (eye-local units
/// of the bot's viewBox 100, origin at the eye's centre, y down).
enum EyeClose: String, CaseIterable, Sendable {
    /// The lower lid rises from the cheek; closed, a ∩ band (a small affirming look).
    case hosnut
    /// The upper lid comes down; closed, a ∪ band (the resting eye).
    case kapak
    /// Kapak's path, ending in a groove pressed into the clay with a lit lip below.
    case kilIzi

    /// Developer page: the blink and the reading squint close as this (default Hoşnut, Eren's leaning).
    static var blink: EyeClose { pick("debug.eyeBlink", .hosnut) }
    /// Developer page: asleep and falling asleep close as this (default Kil izi).
    static var sleep: EyeClose { pick("debug.eyeSleep", .kilIzi) }
    private static func pick(_ key: String, _ fallback: EyeClose) -> EyeClose {
        UserDefaults.standard.string(forKey: key).flatMap(EyeClose.init(rawValue:)) ?? fallback
    }
}

enum EyeShape {
    /// One key: the left corner L, the top and bottom middles T and B, their horizontal handle half-lengths, and the
    /// handles leaving L upward (top edge) and downward (bottom edge). The right side mirrors the left.
    struct Key: Sendable {
        var L: CGPoint, T: CGPoint, B: CGPoint, ht: Double, hb: Double, lu: CGPoint, ld: CGPoint

        static func lerp(_ a: Key, _ b: Key, _ t: Double) -> Key {
            func p(_ x: CGPoint, _ y: CGPoint) -> CGPoint { CGPoint(x: x.x + (y.x - x.x) * t, y: x.y + (y.y - x.y) * t) }
            return Key(L: p(a.L, b.L), T: p(a.T, b.T), B: p(a.B, b.B), ht: a.ht + (b.ht - a.ht) * t, hb: a.hb + (b.hb - a.hb) * t,
                       lu: p(a.lu, b.lu), ld: p(a.ld, b.ld))
        }
    }

    static let rx = 5.6, ry = 9.6
    private static let kappa = 0.5523
    static let open = Key(L: CGPoint(x: -rx, y: 0), T: CGPoint(x: 0, y: -ry), B: CGPoint(x: 0, y: ry), ht: rx * kappa, hb: rx * kappa,
                          lu: CGPoint(x: 0, y: -ry * kappa), ld: CGPoint(x: 0, y: ry * kappa))
    static let lidHalf = Key(L: CGPoint(x: -5.7, y: 0.6), T: CGPoint(x: 0, y: -0.9), B: CGPoint(x: 0, y: 9.5), ht: 3.5, hb: 3.15,
                             lu: CGPoint(x: 1.3, y: -0.25), ld: CGPoint(x: 0, y: 5.1))
    static let lidShut = Key(L: CGPoint(x: -6.0, y: 1.4), T: CGPoint(x: 0, y: 5.0), B: CGPoint(x: 0, y: 8.0), ht: 3.4, hb: 3.7,
                             lu: CGPoint(x: 0.3, y: -0.65), ld: CGPoint(x: -0.1, y: 1.0))
    static let joyHalf = Key(L: CGPoint(x: -5.7, y: 1.2), T: CGPoint(x: 0, y: -5.6), B: CGPoint(x: 0, y: 3.8), ht: 3.3, hb: 3.5,
                             lu: CGPoint(x: 0, y: -3.6), ld: CGPoint(x: 0, y: 1.1))
    static let joyShut = Key(L: CGPoint(x: -6.0, y: 3.6), T: CGPoint(x: 0, y: -0.5), B: CGPoint(x: 0, y: 2.5), ht: 3.7, hb: 3.5,
                             lu: CGPoint(x: 0, y: -0.95), ld: CGPoint(x: 0, y: 0.85))
    static let creaseShut = Key(L: CGPoint(x: -6.0, y: 1.6), T: CGPoint(x: 0, y: 5.3), B: CGPoint(x: 0, y: 7.6), ht: 3.4, hb: 3.6,
                                lu: CGPoint(x: 0.3, y: -0.6), ld: CGPoint(x: -0.1, y: 0.85))

    static func keys(_ c: EyeClose) -> (Key, Key, Key) {
        switch c {
        case .hosnut: (open, joyHalf, joyShut)
        case .kapak: (open, lidHalf, lidShut)
        case .kilIzi: (open, lidHalf, creaseShut)
        }
    }

    /// The key at closure k, piecewise linear through open (0), half (0.5) and closed (1).
    static func key(_ c: EyeClose, _ k: Double) -> Key {
        let (a, b, z) = keys(c), k = min(1, max(0, k))
        return k <= 0.5 ? Key.lerp(a, b, k / 0.5) : Key.lerp(b, z, (k - 0.5) / 0.5)
    }

    /// The eye's outline at `o` (the eye's centre in viewBox units). `tall` > 1 stretches the open eye as the rig's
    /// wide-open moods did (listening: 1.18).
    static func path(_ q: Key, at o: CGPoint, tall: Double = 1) -> Path {
        func P(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: o.x + x, y: o.y + y * tall) }
        let L = q.L, R = CGPoint(x: -q.L.x, y: q.L.y), ru = CGPoint(x: -q.lu.x, y: q.lu.y), rd = CGPoint(x: -q.ld.x, y: q.ld.y)
        var p = Path()
        p.move(to: P(L.x, L.y))
        p.addCurve(to: P(q.T.x, q.T.y), control1: P(L.x + q.lu.x, L.y + q.lu.y), control2: P(q.T.x - q.ht, q.T.y))
        p.addCurve(to: P(R.x, R.y), control1: P(q.T.x + q.ht, q.T.y), control2: P(R.x + ru.x, R.y + ru.y))
        p.addCurve(to: P(q.B.x, q.B.y), control1: P(R.x + rd.x, R.y + rd.y), control2: P(q.B.x + q.hb, q.B.y))
        p.addCurve(to: P(L.x, L.y), control1: P(q.B.x - q.hb, q.B.y), control2: P(L.x + q.ld.x, L.y + q.ld.y))
        p.closeSubpath()
        return p
    }

    /// Kil izi's lit lip: the bottom edge, 0.95 lower (an open stroke).
    static func lip(_ q: Key, at o: CGPoint) -> Path {
        let d = 0.95, L = q.L, R = CGPoint(x: -q.L.x, y: q.L.y), rd = CGPoint(x: -q.ld.x, y: q.ld.y)
        func P(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: o.x + x, y: o.y + y) }
        var p = Path()
        p.move(to: P(R.x + 0.2, R.y + d * 0.5))
        p.addCurve(to: P(q.B.x, q.B.y + d), control1: P(R.x + rd.x, R.y + rd.y + d), control2: P(q.B.x + q.hb, q.B.y + d))
        p.addCurve(to: P(L.x - 0.2, L.y + d * 0.5), control1: P(q.B.x - q.hb, q.B.y + d), control2: P(L.x + q.ld.x, L.y + q.ld.y + d))
        return p
    }

    /// The catch light (r 1.7 at +1.4): its y follows the HELD closure `kh` (a blink covers it, the lid never switches
    /// it off), it shrinks only when the visible eye is too thin to hold it, and the eye path clips it.
    static func catchLight(_ c: EyeClose, k: Double, kh: Double) -> (dy: Double, r: Double, opacity: Double) {
        let q = key(c, k), room = q.B.y - q.T.y
        let r = 1.7 * min(1, max(0, (room - 7) / 3.2))
        let y0 = max(-4.32, key(c, kh).T.y + 2.2)
        return (min(y0, q.B.y - r - 0.4), r, min(1, max(0, r / 0.7)))
    }

    /// Kil izi: past k 0.7 the ink turns into the groove (smoothstep over 0.3).
    static func crease(_ k: Double) -> Double { let x = min(1, max(0, (k - 0.7) / 0.3)); return x * x * (3 - 2 * x) }

    /// The blink's closure b at time `t` since it began: 0 → 1 in 70 ms, held 20 ms, 1 → 0 in 100 ms (smoothsteps).
    static let blinkDown = 0.07, blinkHold = 0.02, blinkUp = 0.10
    static var blinkLength: Double { blinkDown + blinkHold + blinkUp }
    static func blink(at t: Double) -> Double {
        func sm(_ x: Double) -> Double { let x = min(1, max(0, x)); return x * x * (3 - 2 * x) }
        if t < blinkDown { return sm(t / blinkDown) }
        if t < blinkDown + blinkHold { return 1 }
        return 1 - sm((t - blinkDown - blinkHold) / blinkUp)
    }
}
