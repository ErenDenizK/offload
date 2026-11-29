import SwiftUI

/// The bot (design_spec §5.11): the plain ball drawn from `Tokens.Bot` (viewBox 100) and the rig's life on it, as the
/// prototype's rig does it: a blink every 3–7 s (a double one time in seven, never held shut), breath from value noise
/// (never a sine), a slow gaze drift, and the mood's openness, gaze and size. Still in the Gallery and under Reduce
/// Motion (the blink stays).
struct BotView: View {
    var mood: BotMood = .idle
    @Environment(\.botStill) private var still
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rig = BotRig()

    var body: some View {
        let s = Tokens.Surfaces.bot
        Group {
            if still {
                Canvas { ctx, size in BotDrawing.drawAll(in: &ctx, size: size, pose: .rest) }
            } else {
                // The rig's life is slow (a 160 ms blink, breaths of seconds): 30 updates a second are enough, and a
                // full-rate Canvas over the pop's blur cost ~30 ms a frame on the simulator.
                TimelineView(.animation(minimumInterval: BotRig.interval)) { tl in
                    let pose = rig.pose(at: tl.date.timeIntervalSinceReferenceDate, mood: mood, calm: reduceMotion)
                    Canvas { ctx, size in BotDrawing.drawAll(in: &ctx, size: size, pose: pose) }
                }
            }
        }
        .frame(width: s.size[0].pt, height: s.size[1].pt)
        .accessibilityHidden(true)
    }
}

/// The rig's moods (prototype MOODS): openness, gaze target, drift, size, breath period (s) and how much it breathes.
struct BotMood: Equatable, Sendable {
    var open = 1.0, gx = 0.0, gy = 0.0, drift = 1.0, grow = 1.0, breath = 5.5, bobK = 0.45
    static let idle = BotMood()
    static let attend = BotMood(open: 1.05, gx: -0.55, gy: 0.1, drift: 0.3, grow: 1.02, breath: 4.5, bobK: 0.5)
    static let listen = BotMood(open: 1.18, gx: 0.6, gy: -0.05, drift: 0, grow: 1.1, breath: 2.4, bobK: 0.7)
    static let wait = BotMood(open: 0.95, gx: 0.2, gy: -0.7, drift: 0.4, grow: 0.97, breath: 5, bobK: 0.4)
    static let think = BotMood(open: 0.6, gx: -0.75, gy: -0.9, drift: 0, grow: 0.93, breath: 1.6, bobK: 0.6)
    static let speak = BotMood(open: 1, gx: 0.6, gy: 0.15, drift: 0, grow: 1.02, breath: 3.2, bobK: 0.5)
}

/// Gestures asked of the resting bot from outside (prototype botGesture): the nod after a thing closes or lands.
@MainActor enum BotCue {
    /// When the last nod started (seconds, the rig's clock); two soft dips with the eyes down over `nodDuration`.
    static var nodAt: Double = -10
    static let nodDuration: Double = 0.8
    static func nod(after delay: Double = 0) { nodAt = Date.timeIntervalSinceReferenceDate + delay }
}

/// One frame of the rig: eye openness (mood × blink), gaze, breath bob (viewBox units) and size.
struct BotPose { var open = 1.0, gazeX = 0.0, gazeY = 0.0, bob = 0.0, grow = 1.0
    static let rest = BotPose() }

/// The rig's clock-driven state (prototype bot rig `frame`): blink schedule, drift target, eased gaze and size.
@MainActor final class BotRig {
    static let interval: Double = 1.0 / 30
    private var last: Double?
    private var nextBlink = 2 + Double.random(in: 0..<3), blinkT = -1.0, double = false
    private var driftT = 0.0, drift = (x: 0.0, y: 0.0)
    private var gaze = (x: 0.0, y: 0.0), grow = 1.0, open = 1.0
    private let noise: [Double] = (0..<64).map { _ in Double.random(in: 0..<1) }

    private func vnoise(_ x: Double) -> Double {
        func n(_ x: Double) -> Double {
            let i = Int(floor(x)), f = x - floor(x), u = f * f * (3 - 2 * f)
            return noise[i & 63] * (1 - u) + noise[(i + 1) & 63] * u
        }
        return (n(x) * 0.67 + n(x * 2.1 + 17) * 0.33) * 2 - 1
    }

    func pose(at t: Double, mood m: BotMood, calm: Bool) -> BotPose {
        let dt = min(0.1, last.map { t - $0 } ?? 0); last = t
        func ease(_ a: Double, _ b: Double, _ k: Double) -> Double { a + (b - a) * min(1, k) }
        driftT -= dt
        if driftT <= 0 { driftT = 2 + Double.random(in: 0..<4); drift = (Double.random(in: -1...1) * 0.6, Double.random(in: -1...1) * 0.35) }
        let d = calm ? 0 : m.drift
        gaze = (ease(gaze.x, m.gx + drift.x * d, dt * 5), ease(gaze.y, m.gy + drift.y * d, dt * 5))
        var blink = 1.0
        if blinkT < 0 { nextBlink -= dt; if nextBlink <= 0 { blinkT = 0 } }
        if blinkT >= 0 {
            blinkT += dt
            let q = blinkT / 0.16
            blink = q < 0.5 ? 1 - q * 2 * 0.92 : 0.08 + (q - 0.5) * 2 * 0.92
            if q >= 1 {
                blink = 1; blinkT = -1
                if double { nextBlink = 3 + Double.random(in: 0..<4); double = false }
                else if Double.random(in: 0..<1) < 0.15 { double = true; nextBlink = 0.12 }
                else { nextBlink = 3 + Double.random(in: 0..<4) }
            }
        }
        open = ease(open, m.open, dt * 6)
        grow = ease(grow, m.grow, dt * 4)
        var bob = calm ? 0 : vnoise(t / m.breath * 1.6) * 1.4 * m.bobK
        var gy = gaze.y, o = open * blink
        let q = (t - BotCue.nodAt) / BotCue.nodDuration
        if q >= 0 && q < 1 {
            // The nod: two soft dips (viewBox units), the eyes looking down and softening.
            let dip = sin(.pi * 2 * q); bob += dip * dip * 3; gy += 0.6 * sin(.pi * q); o *= 1 - 0.15 * sin(.pi * q)
        }
        return BotPose(open: o, gazeX: gaze.x, gazeY: gy, bob: bob, grow: grow)
    }
}

private struct BotStillKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    /// The Gallery draws the bot at rest, without the rig (stable captures).
    var botStill: Bool { get { self[BotStillKey.self] } set { self[BotStillKey.self] = newValue } }
}

enum BotDrawing {
    /// All elements with the pose applied: the body bobs and grows, the bead eyes open, close and look (rig `draw`).
    static func drawAll(in ctx: inout GraphicsContext, size: CGSize, pose: BotPose) {
        let k = size.width / 100
        ctx.translateBy(x: size.width / 2, y: size.height / 2)
        ctx.scaleBy(x: pose.grow, y: pose.grow)
        ctx.translateBy(x: -size.width / 2, y: -size.height / 2 + pose.bob * k)
        ctx.scaleBy(x: k, y: k)
        for var e in Tokens.Bot.elements {
            switch e["class"] {
            case "el", "er":
                let side: Double = e["class"] == "el" ? -1 : 1
                let cx = (num(e, "cx") - side * 0) + pose.gazeX * 5, cy = num(e, "cy") + pose.gazeY * 4.5
                e["cx"] = "\(cx)"; e["cy"] = "\(cy)"; e["ry"] = "\(max(0.6, 9.6 * pose.open))"
            case "cl", "cr":
                let ry = 9.6 * pose.open
                e["cx"] = "\(num(e, "cx") + pose.gazeX * 5)"
                e["cy"] = "\(num(e, "cy") + 9.6 * 0.45 - ry * 0.45 + pose.gazeY * 4.5)"
                e["opacity"] = pose.open > 0.35 ? "1" : "0"
            default: break
            }
            draw(e, in: &ctx)
        }
    }

    static func num(_ e: [String: String], _ k: String) -> CGFloat { CGFloat(Double(e[k] ?? "") ?? 0) }

    static func draw(_ e: [String: String], in ctx: inout GraphicsContext) {
        let path: Path
        switch e["tag"] {
        case "ellipse":
            let cx = num(e, "cx"), cy = num(e, "cy"), rx = num(e, "rx"), ry = num(e, "ry")
            path = Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: 2 * rx, height: 2 * ry))
        case "circle":
            let cx = num(e, "cx"), cy = num(e, "cy"), r = num(e, "r")
            path = Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r))
        case "path":
            path = SVGPath.path(e["d"] ?? "")
        default:
            return
        }
        var l = ctx
        if let o = e["opacity"], let v = Double(o) { l.opacity = v }
        if e["filter"] != nil { l.addFilter(.blur(radius: Tokens.Bot.softBlur)) }
        guard let fill = e["fill"] else { return }
        if fill.hasPrefix("url(#") {
            let id = String(fill.dropFirst(5).dropLast())
            l.fill(path, with: MarkDrawing.shading(.gradient(id), box: path.boundingRect, area: Tokens.areaColor(.okul)))
        } else if let c = cssColor(fill) {
            l.fill(path, with: .color(c.color))
        }
    }

    /// "#rrggbb" or "rgba(r,g,b,a)" as the bot's element data writes them.
    static func cssColor(_ s: String) -> RGBA? {
        if s.hasPrefix("#"), s.count == 7, let v = Int(s.dropFirst(), radix: 16) {
            return RGBA((v >> 16) & 255, (v >> 8) & 255, v & 255, 1)
        }
        if s.hasPrefix("rgba(") {
            let p = s.dropFirst(5).dropLast().split(separator: ",").map { Double($0.trimmingCharacters(in: .whitespaces)) ?? 0 }
            if p.count == 4 { return RGBA(Int(p[0]), Int(p[1]), Int(p[2]), p[3]) }
        }
        return nil
    }
}

/// The home's bottom fade (Surfaces.homeFade): a mask over the scrolling column, so content thins out above the bot.
/// The mask's one linear layer, its stops resolved against the height as CSS does.
struct HomeFade: View {
    var body: some View {
        GeometryReader { geo in
            let g = Tokens.Surfaces.homeFade.mask.first.map {
                PlateGeometry.gradient($0.stops, ray: geo.size.height, area: Tokens.Palette.fg, fontSize: Tokens.TypeScale.body)
            } ?? Gradient(colors: [.black])
            LinearGradient(gradient: g, startPoint: .top, endPoint: .bottom)
        }
    }
}
