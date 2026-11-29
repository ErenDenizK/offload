import SwiftUI

/// Parses SVG path data (the mark and leaf paths in `Tokens`) into a SwiftUI `Path` in its own viewBox units.
/// Supports M m L l H h V v C c Q q A a Z z, which is everything the prototype's paths use.
enum SVGPath {
    static func path(_ d: String) -> Path {
        var p = Path()
        var t = Tokenizer(d)
        var cmd: Character = "M"
        var cur = CGPoint.zero, start = CGPoint.zero
        while let c = t.nextCommandOrNil(current: cmd) {
            cmd = c
            let rel = c.isLowercase
            func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { rel ? CGPoint(x: cur.x + x, y: cur.y + y) : CGPoint(x: x, y: y) }
            switch Character(c.uppercased()) {
            case "M":
                guard let x = t.number(), let y = t.number() else { return p }
                cur = pt(x, y); start = cur; p.move(to: cur)
                cmd = rel ? "l" : "L"   // further pairs are line-tos
            case "L":
                guard let x = t.number(), let y = t.number() else { return p }
                cur = pt(x, y); p.addLine(to: cur)
            case "H":
                guard let x = t.number() else { return p }
                cur = CGPoint(x: rel ? cur.x + x : x, y: cur.y); p.addLine(to: cur)
            case "V":
                guard let y = t.number() else { return p }
                cur = CGPoint(x: cur.x, y: rel ? cur.y + y : y); p.addLine(to: cur)
            case "C":
                guard let x1 = t.number(), let y1 = t.number(), let x2 = t.number(), let y2 = t.number(),
                      let x = t.number(), let y = t.number() else { return p }
                let c1 = pt(x1, y1), c2 = pt(x2, y2), e = pt(x, y)
                p.addCurve(to: e, control1: c1, control2: c2); cur = e
            case "Q":
                guard let x1 = t.number(), let y1 = t.number(), let x = t.number(), let y = t.number() else { return p }
                let c1 = pt(x1, y1), e = pt(x, y)
                p.addQuadCurve(to: e, control: c1); cur = e
            case "A":
                guard let rx = t.number(), let ry = t.number(), let rot = t.number(),
                      let large = t.flag(), let sweep = t.flag(), let x = t.number(), let y = t.number() else { return p }
                let e = pt(x, y)
                addArc(&p, from: cur, to: e, rx: rx, ry: ry, rotation: rot, large: large, sweep: sweep); cur = e
            case "Z":
                p.closeSubpath(); cur = start
            default:
                return p
            }
        }
        return p
    }

    /// SVG elliptical arc (endpoint form) → centre form, drawn as cubic segments (W3C SVG 1.1 appendix F.6).
    private static func addArc(_ p: inout Path, from a: CGPoint, to b: CGPoint, rx rx0: CGFloat, ry ry0: CGFloat,
                               rotation: CGFloat, large: Bool, sweep: Bool) {
        var rx = abs(rx0), ry = abs(ry0)
        guard rx > 0, ry > 0, a != b else { p.addLine(to: b); return }
        let phi = rotation * .pi / 180, cp = cos(phi), sp = sin(phi)
        let dx = (a.x - b.x) / 2, dy = (a.y - b.y) / 2
        let x1 = cp * dx + sp * dy, y1 = -sp * dx + cp * dy
        let lam = (x1 * x1) / (rx * rx) + (y1 * y1) / (ry * ry)
        if lam > 1 { let s = sqrt(lam); rx *= s; ry *= s }
        let num = rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1
        let den = rx * rx * y1 * y1 + ry * ry * x1 * x1
        var k = sqrt(max(0, num / den)); if large == sweep { k = -k }
        let cx1 = k * rx * y1 / ry, cy1 = -k * ry * x1 / rx
        let cx = cp * cx1 - sp * cy1 + (a.x + b.x) / 2, cy = sp * cx1 + cp * cy1 + (a.y + b.y) / 2
        func ang(_ ux: CGFloat, _ uy: CGFloat, _ vx: CGFloat, _ vy: CGFloat) -> CGFloat {
            let s: CGFloat = (ux * vy - uy * vx) < 0 ? -1 : 1
            let d = (ux * vx + uy * vy) / (sqrt(ux * ux + uy * uy) * sqrt(vx * vx + vy * vy))
            return s * acos(max(-1, min(1, d)))
        }
        let t1 = ang(1, 0, (x1 - cx1) / rx, (y1 - cy1) / ry)
        var dt = ang((x1 - cx1) / rx, (y1 - cy1) / ry, (-x1 - cx1) / rx, (-y1 - cy1) / ry)
        if !sweep && dt > 0 { dt -= 2 * .pi } else if sweep && dt < 0 { dt += 2 * .pi }
        let n = max(1, Int(ceil(abs(dt) / (.pi / 2))))
        let step = dt / CGFloat(n)
        let h = 4 / 3 * tan(step / 4)
        func onEllipse(_ t: CGFloat) -> CGPoint {
            CGPoint(x: cx + rx * cos(t) * cp - ry * sin(t) * sp, y: cy + rx * cos(t) * sp + ry * sin(t) * cp)
        }
        func deriv(_ t: CGFloat) -> CGPoint {
            CGPoint(x: -rx * sin(t) * cp - ry * cos(t) * sp, y: -rx * sin(t) * sp + ry * cos(t) * cp)
        }
        var t = t1
        for _ in 0..<n {
            let p0 = onEllipse(t), p3 = onEllipse(t + step), d0 = deriv(t), d3 = deriv(t + step)
            p.addCurve(to: p3, control1: CGPoint(x: p0.x + h * d0.x, y: p0.y + h * d0.y),
                       control2: CGPoint(x: p3.x - h * d3.x, y: p3.y - h * d3.y))
            t += step
        }
    }

    private struct Tokenizer {
        let s: [Character]; var i = 0
        init(_ d: String) { s = Array(d) }
        mutating func skip() { while i < s.count, s[i] == " " || s[i] == "," || s[i] == "\n" || s[i] == "\t" { i += 1 } }
        /// The next command letter, or the current one again when numbers follow (implicit repetition).
        mutating func nextCommandOrNil(current: Character) -> Character? {
            skip(); guard i < s.count else { return nil }
            if s[i].isLetter { defer { i += 1 }; return s[i] }
            return current
        }
        mutating func flag() -> Bool? {
            skip(); guard i < s.count, s[i] == "0" || s[i] == "1" else { return nil }
            defer { i += 1 }; return s[i] == "1"
        }
        mutating func number() -> CGFloat? {
            skip(); let st = i
            if i < s.count, s[i] == "-" || s[i] == "+" { i += 1 }
            var dot = false
            while i < s.count, s[i].isNumber || (s[i] == "." && !dot) { if s[i] == "." { dot = true }; i += 1 }
            if i < s.count, s[i] == "e" || s[i] == "E" {
                i += 1; if i < s.count, s[i] == "-" || s[i] == "+" { i += 1 }
                while i < s.count, s[i].isNumber { i += 1 }
            }
            guard i > st, let v = Double(String(s[st..<i])) else { i = st; return nil }
            return CGFloat(v)
        }
    }
}

/// A path drawn from SVG data, scaled from its viewBox into the frame it is given.
struct SVGShape: Shape {
    let d: String
    let viewBox: CGSize
    func path(in rect: CGRect) -> Path {
        SVGPath.path(d).applying(CGAffineTransform(scaleX: rect.width / viewBox.width, y: rect.height / viewBox.height)
            .concatenating(CGAffineTransform(translationX: rect.minX, y: rect.minY)))
    }
}
