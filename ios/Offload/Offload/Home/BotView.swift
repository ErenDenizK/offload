import SwiftUI

/// The bot (design_spec §5.11): the plain ball drawn from `Tokens.Bot` (viewBox 100) and the rig's life on it, as the
/// prototype's rig does it: a blink every 3–7 s (a double one time in seven, never held shut), breath from value noise
/// (never a sine), a slow gaze drift, and the mood's openness, gaze and size. Still in the Gallery and under Reduce
/// Motion (the blink stays).
struct BotView: View {
    var mood: BotMood = .idle
    /// The thinking state's wait (round 6, behind `-thinkingProps`): the body's moves, the cloud and the props.
    var thinking: ThinkingWait? = nil
    /// The home's resting bot: it draws the prop it takes out at rest (§97, IdleProps), read on every frame.
    var idleProps = false
    @Environment(\.botStill) private var still
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rig = BotRig()
    @Environment(\.world) private var world

    var body: some View {
        let w = world, d = Self.diameter, m = d * (thinking == nil && !idleProps ? Self.bleed : Self.thinkingBleed)
        Group {
            if still {
                Canvas { ctx, _ in ctx.translateBy(x: m, y: m); BotDrawing.drawAll(in: &ctx, size: CGSize(width: d, height: d), pose: .rest, world: w) }
            } else {
                // T97 #1: at the display's rate (at 30 a second the breath, blink, crouch and squash stepped against the
                // bot's own 120 Hz moves). The old reason (a full-rate Canvas under the pop's blur) is gone: the pop's
                // bot is held still and the blurred copies draw no bot. Geliştirici › "Bot 30 Hz" compares the old rate.
                TimelineView(.animation(minimumInterval: BotRig.slow ? BotRig.interval : nil)) { tl in
                    let now = tl.date.timeIntervalSinceReferenceDate
                    let wait = (thinking ?? (idleProps ? IdleProps.shared.wait : nil)).flatMap { $0.finished ? nil : $0 }
                    let pose: BotPose = {
                        var p = rig.pose(at: now, mood: mood, calm: reduceMotion)
                        if let wait { wait.tick(now); wait.apply(to: &p, rig: rig) }
                        return p
                    }()
                    let frame = wait?.frame()
                    Canvas { ctx, _ in
                        ctx.translateBy(x: m, y: m)
                        if let wait = frame {
                            var u = ctx; u.scaleBy(x: d / 100, y: d / 100)
                            ThinkingDrawing.props(wait, front: false, in: &u, world: w)
                            BotDrawing.drawAll(in: &ctx, size: CGSize(width: d, height: d), pose: pose, world: w)
                            ThinkingDrawing.props(wait, front: true, in: &u, world: w)
                            ThinkingDrawing.cloud(wait, in: &u, world: w)
                            #if DEBUG
                            ThinkingDrawing.clock(wait, in: &u)
                            #endif
                        } else {
                            BotDrawing.drawAll(in: &ctx, size: CGSize(width: d, height: d), pose: pose, world: w)
                        }
                    }
                }
            }
        }
        // The canvas is larger than the bot's frame on every side, so nothing the rig does is cut: at the listen
        // mood's grow (1.1) the ball's foot, its shadow (viewBox y 99.2) and its glow (100.9) pass the 100-unit box,
        // and a canvas the size of the frame cut them into a straight line (T85 #3). Layout still sees the diameter.
        .frame(width: d + 2 * m, height: d + 2 * m)
        .frame(width: d, height: d)
        .accessibilityHidden(true)
    }

    /// Native choice (NativeChoices.botGrow, D64 #4): the bot 20 % larger than the prototype's 56 everywhere it rests.
    /// The one factor: the home bot, the pop's slot and the stage (its scale is relative to this) all follow it.
    static let grow = NativeChoices.botGrow
    /// Drawing room around the frame, as a share of the diameter (grow 1.1 plus the shadow's blur needs ~0.08).
    static let bleed: CGFloat = 0.2
    /// With the thinking props: room below for the prop's floor and above for the cloud (the frame stays the diameter).
    static let thinkingBleed: CGFloat = 1.0
    /// The bot's diameter at rest on the home (56 × 1.2 = 67.2).
    static let diameter = Tokens.Surfaces.bot.size[0].pt * grow
    /// The pop's bot slot (40 × 1.2 = 48).
    static let slot = Tokens.Surfaces.popBotslot.size[0].pt * grow
    /// The resting bot's gaps to the frame's right and bottom edges stay the prototype's (16, 24): it grows inward.
    static var rightGap: CGFloat { let f = Tokens.Layout.frame, b = Tokens.Surfaces.bot; return f.width - b.offset.width - b.size[0].pt }
    static var bottomGap: CGFloat { let f = Tokens.Layout.frame, b = Tokens.Surfaces.bot; return f.height - b.offset.height - b.size[1].pt }
    /// The resting bot's centre in a box of `size`.
    static func rest(in size: CGSize) -> CGPoint {
        CGPoint(x: size.width - rightGap - diameter / 2, y: size.height - bottomGap - diameter / 2)
    }
}

/// The rig's moods (prototype MOODS): openness, gaze target, drift, size, breath period (s) and how much it breathes.
struct BotMood: Equatable, Sendable {
    var open = 1.0, gx = 0.0, gy = 0.0, drift = 1.0, grow = 1.0, breath = 5.5, bobK = 0.45
    /// At rest on the home: the rest life (NativeChoices.RestLife) in place of the plain drift and bob.
    var rest = false
    /// False: the eyes stay where `open` puts them (asleep: shut, no blink).
    var blinks = true
    static let idle = BotMood(rest: true)
    /// The first run's step 1: eyes held at the closed line, no blink, a slower breath, no drift.
    static let asleep = BotMood(open: 0, gx: 0, gy: 0.4, drift: 0, grow: 0.98, breath: 9, bobK: 0.35, blinks: false)
    static let attend = BotMood(open: 1.05, gx: -0.55, gy: 0.1, drift: 0.3, grow: 1.02, breath: 4.5, bobK: 0.5)
    static let listen = BotMood(open: 1.18, gx: 0.6, gy: -0.05, drift: 0, grow: 1.1, breath: 2.4, bobK: 0.7)
    static let wait = BotMood(open: 0.95, gx: 0.2, gy: -0.7, drift: 0.4, grow: 0.97, breath: 5, bobK: 0.4)
    static let think = BotMood(open: 0.6, gx: -0.75, gy: -0.9, drift: 0, grow: 0.93, breath: 1.6, bobK: 0.6)
    static let speak = BotMood(open: 1, gx: 0.6, gy: 0.15, drift: 0, grow: 1.02, breath: 3.2, bobK: 0.5)
}

/// Gestures asked of the bot from outside (prototype rig `gesture`), one at a time, blended over the mood:
/// the nod (two soft dips, eyes down: a dropped thing), the settle (a short sink on arrival after travel) and the
/// settled breath (a breath in, then it sinks and its eyes soften: a thing closed, a share, a work, placing held).
@MainActor enum BotCue {
    enum Gesture: Sendable { case nod, settle, settled, antic
        /// Prototype durations (s): nod 800, settle 450, settled 1900 ms; antic (the crouch as it pushes off) 400.
        var duration: Double { switch self { case .nod: 0.8; case .settle: 0.45; case .settled: 1.9; case .antic: 0.4 } }
    }
    /// The last gesture and when it starts (the rig's clock, reference-date seconds).
    static var current: (gesture: Gesture, at: Double) = (.nod, -10)
    static func play(_ g: Gesture, after delay: Double = 0) { current = (g, Date.timeIntervalSinceReferenceDate + delay) }

    /// The gesture's offsets at time t (prototype rig `step`): squash sq, body offset gy (viewBox units), eye-gaze
    /// dip gyA. Authored to return to zero, so nothing jumps when one ends or another starts.
    static func offsets(at t: Double) -> (sq: Double, gy: Double, gyA: Double) {
        let (g, t0) = current, tt = t - t0
        guard tt >= 0, tt < g.duration else { return (0, 0, 0) }
        func hump(_ x: Double, _ a: Double, _ b: Double) -> Double { x <= a || x >= b ? 0 : 0.5 - 0.5 * cos(2 * .pi * (x - a) / (b - a)) }
        func sm(_ x: Double) -> Double { let x = max(0, min(1, x)); return x * x * (3 - 2 * x) }
        func plat(_ x: Double, _ a: Double, _ b: Double, _ r: Double, _ f: Double) -> Double { x <= a || x >= b ? 0 : min(sm((x - a) / r), sm((b - x) / f)) }
        switch g {
        case .nod:
            let a = hump(tt, 0, 0.4), b = hump(tt, 0.38, 0.78)
            return (0.06 * a + 0.04 * b, 3 * a + 2 * b, (0.9 * a + 0.6 * b) * 0.5)
        case .antic:
            return (0.07 * hump(tt, 0, 0.34), 0, 0)
        case .settle:
            let a = hump(tt, 0, 0.42)
            return (0.07 * a, 2 * a, 0)
        case .settled:
            return (-0.05 * hump(tt, 0, 0.6) + 0.1 * plat(tt, 0.45, 1.9, 0.35, 0.6),
                    -4 * hump(tt, 0, 0.6) + 3 * plat(tt, 0.5, 1.9, 0.3, 0.5),
                    0.3 * plat(tt, 0.5, 1.8, 0.25, 0.35) * 0.5)
        }
    }
}

/// One frame of the rig: the eyes' held openness and the blink's closure, gaze, breath bob (viewBox units) and size.
struct BotPose { var open = 1.0, gazeX = 0.0, gazeY = 0.0, bob = 0.0, grow = 1.0, sx = 1.0, sy = 1.0
    /// The thinking state's body (round 6): a turn about the foot (degrees), a shift (bot units), the screen's light.
    var rot = 0.0, px = 0.0, py = 0.0, glow = 0.0
    /// Where the screen's light falls on the face (ball units; nil: the default, below-front).
    var glowAt: CGPoint? = nil
    /// The shadow on the ground under a floating body: its scale and opacity (1 at rest on the ground).
    var shadow = 1.0
    /// §99: the blink's closure over the held openness (0 none, 1 shut), and whether the eyes close as in sleep.
    var blink = 0.0, sleepy = false
    static let rest = BotPose() }

/// The rig's clock-driven state (prototype bot rig `frame`): blink schedule, drift target, eased gaze and size.
@MainActor final class BotRig {
    /// The old rate, only behind Geliştirici's "Bot 30 Hz" switch (to be deleted after his word, T97 #1).
    static let interval: Double = 1.0 / 30
    static let slowKey = "bot.30hz"
    static var slow: Bool { UserDefaults.standard.bool(forKey: slowKey) }
    private var last: Double?
    private var nextBlink = 2 + Double.random(in: 0..<3), blinkT = -1.0, double = false
    private var driftT = 0.0, drift = (x: 0.0, y: 0.0)
    private var gaze = (x: 0.0, y: 0.0), grow = 1.0, open = 1.0
    /// §99: the sleep shape from the moment the eyes are held shut (asleep) until they are fully open again, so the
    /// shape never swaps while the eye is closed.
    private var sleepShape = false
    private var saccadeT = 0.0, saccade = (x: 0.0, y: 0.0)
    private var lookAt = Double.random(in: NativeChoices.RestLife.lookEvery), lookT = -1.0, lookSide = 1.0
    private let noise: [Double] = (0..<64).map { _ in Double.random(in: 0..<1) }

    private func vnoise(_ x: Double) -> Double {
        func n(_ x: Double) -> Double {
            let i = Int(floor(x)), f = x - floor(x), u = f * f * (3 - 2 * f)
            return noise[i & 63] * (1 - u) + noise[(i + 1) & 63] * u
        }
        return (n(x) * 0.67 + n(x * 2.1 + 17) * 0.33) * 2 - 1
    }

    #if DEBUG
    /// Perf runs: how many poses the rigs drew (the rig's draw rate, T97 #1).
    nonisolated(unsafe) static var poses = 0
    #endif

    /// The thinking state hands the gaze and size back where it left them, so the rig eases on from there.
    func adopt(gazeX: Double, gazeY: Double, grow g: Double) { gaze = (gazeX, gazeY); grow = g }

    func pose(at t: Double, mood m: BotMood, calm: Bool) -> BotPose {
        #if DEBUG
        Self.poses += 1
        #endif
        let dt = min(0.1, last.map { t - $0 } ?? 0); last = t
        func ease(_ a: Double, _ b: Double, _ k: Double) -> Double { a + (b - a) * min(1, k) }
        driftT -= dt
        if driftT <= 0 { driftT = 2 + Double.random(in: 0..<4); drift = (Double.random(in: -1...1) * 0.6, Double.random(in: -1...1) * 0.35) }
        let d = calm ? 0 : m.drift
        let R = NativeChoices.RestLife.self
        if m.rest && !calm {
            // A saccade every 1.4–3.4 s, some of them back to the centre; now and then a look aside and back.
            saccadeT -= dt
            if saccadeT <= 0 {
                saccadeT = Double.random(in: R.saccadeEvery)
                saccade = Double.random(in: 0..<1) < R.backToCentre ? (0, 0)
                    : (Double.random(in: -1...1) * R.saccadeX, Double.random(in: -1...1) * R.saccadeY)
            }
            lookAt -= dt
            if lookT < 0, lookAt <= 0 { lookT = 0; lookSide = Bool.random() ? 1 : -1 }
            var gx = m.gx + saccade.x, gy = m.gy + saccade.y
            if lookT >= 0 {
                lookT += dt
                let q = lookT / R.lookFor
                if q >= 1 { lookT = -1; lookAt = Double.random(in: R.lookEvery) }
                else { let h = sin(.pi * q); gx = gx * (1 - h) + lookSide * R.lookX * h; gy *= 1 - h }
            }
            gaze = (ease(gaze.x, gx, dt * R.gazeEase), ease(gaze.y, gy, dt * R.gazeEase))
        } else {
            gaze = (ease(gaze.x, m.gx + drift.x * d, dt * 5), ease(gaze.y, m.gy + drift.y * d, dt * 5))
        }
        // §99: the blink closes the eye from where it is held (70 ms down, 20 held, 100 up).
        var blink = 0.0
        if blinkT < 0, m.blinks { nextBlink -= dt; if nextBlink <= 0 { blinkT = 0 } }
        if blinkT >= 0 {
            blinkT += dt
            blink = EyeShape.blink(at: blinkT)
            if blinkT >= EyeShape.blinkLength {
                blink = 0; blinkT = -1
                if double { nextBlink = 3 + Double.random(in: 0..<4); double = false }
                else if Double.random(in: 0..<1) < 0.15 { double = true; nextBlink = NativeChoices.RestLife.doubleBlinkGap }
                else { nextBlink = 3 + Double.random(in: 0..<4) }
            }
        }
        open = ease(open, m.open, dt * 6)
        if !m.blinks { sleepShape = true } else if open > 0.98 { sleepShape = false }
        grow = ease(grow, m.grow, dt * 4)
        let breathN = calm ? 0 : vnoise(t / m.breath * 1.6)
        var bob = m.rest ? breathN * R.bob : breathN * 1.4 * m.bobK
        // At rest the breath squashes a little, and the body floats above its shadow.
        let breathSq = m.rest ? breathN * R.squash : 0
        var shadow = 1.0
        if m.rest && !calm {
            let hover = R.hover * (1 + R.hoverVary * vnoise(t / R.hoverPeriod + 31))
            bob -= hover
            shadow = 1 - R.shadowGive * hover / (R.hover * (1 + R.hoverVary))
        }
        // The gesture on top (none under Reduce Motion: posture stays, the blink stays).
        let g = calm ? (sq: 0.0, gy: 0.0, gyA: 0.0) : BotCue.offsets(at: t)
        bob += g.gy
        let gy = gaze.y + g.gyA
        return BotPose(open: open, gazeX: gaze.x, gazeY: gy, bob: bob, grow: grow,
                       sx: 1 + g.sq * 0.7 + breathSq * R.squashX, sy: 1 - g.sq - breathSq, shadow: shadow, blink: blink, sleepy: sleepShape)
    }
}

private struct BotStillKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    /// The Gallery draws the bot at rest, without the rig (stable captures).
    var botStill: Bool { get { self[BotStillKey.self] } set { self[BotStillKey.self] = newValue } }
}

enum BotDrawing {
    /// All elements with the pose applied: the body bobs and grows, the bead eyes open, close and look (rig `draw`).
    /// Every gradient stop and fill is the world's (`World.repaintBot`, docs/handoff/WORLDS.md §4.4).
    static func drawAll(in ctx: inout GraphicsContext, size: CGSize, pose: BotPose, world w: World) {
        let k = size.width / 100
        // The shadow stays on the ground (no bob, no float); it shrinks and fades as the body rises.
        if pose.shadow != 1, var sh = Tokens.Bot.elements.first(where: { $0["class"] == "o-rig-shadow" }) {
            var s = ctx
            s.translateBy(x: size.width / 2, y: size.height / 2); s.scaleBy(x: pose.grow, y: pose.grow)
            s.translateBy(x: -size.width / 2, y: -size.height / 2); s.scaleBy(x: k, y: k)
            sh["rx"] = "\(num(sh, "rx") * pose.shadow)"; sh["ry"] = "\(num(sh, "ry") * pose.shadow)"
            sh["opacity"] = "\(num(sh, "opacity") * pose.shadow)"
            draw(sh, world: w, in: &s)
        }
        if pose.rot != 0 || pose.px != 0 || pose.py != 0 {   // the thinking state: about the foot (viewBox 50, 96)
            ctx.translateBy(x: (50 + pose.px) * k, y: (96 + pose.py) * k); ctx.rotate(by: .degrees(pose.rot)); ctx.translateBy(x: -50 * k, y: -96 * k)
        }
        ctx.translateBy(x: size.width / 2, y: size.height / 2)
        ctx.scaleBy(x: pose.grow, y: pose.grow)
        ctx.translateBy(x: -size.width / 2, y: -size.height / 2 + pose.bob * k)
        ctx.scaleBy(x: k, y: k)
        // The gesture's squash, from the bot's foot (viewBox 50, 92), as the prototype's body transform.
        ctx.translateBy(x: 50, y: 92); ctx.scaleBy(x: pose.sx, y: pose.sy); ctx.translateBy(x: -50, y: -92)
        for var e in Tokens.Bot.elements {
            if pose.shadow != 1, e["class"] == "o-rig-shadow" { continue }   // drawn above, on the ground
            switch e["class"] {
            case "el", "er":
                drawEye(e, pose: pose, world: w, in: &ctx)
                continue
            case "cl", "cr":
                drawCatch(e, pose: pose, world: w, in: &ctx)
                continue
            default: break
            }
            draw(e, world: w, in: &ctx)
        }
        ThinkingDrawing.faceLight(pose.glow, at: pose.glowAt, in: &ctx, world: w)
    }

    /// §99: the eye's closure now: the held closure, and the blink closing it from there.
    private static func closure(_ pose: BotPose) -> (shape: EyeClose, k: Double, kh: Double, tall: Double) {
        let kh = 1 - min(1, max(0, pose.open))
        return (pose.sleepy ? EyeClose.sleep : EyeClose.blink, kh + (1 - kh) * pose.blink, kh, max(1, pose.open))
    }

    private static func eyeCentre(_ e: [String: String], _ pose: BotPose) -> CGPoint {
        CGPoint(x: num(e, "cx") + pose.gazeX * 5, y: num(e, "cy") + pose.gazeY * 4.5)
    }

    /// The eye: one path through the three keys of its closing shape (EyeShape); Kil izi turns into a groove with a lit
    /// lip as it shuts.
    private static func drawEye(_ e: [String: String], pose: BotPose, world w: World, in ctx: inout GraphicsContext) {
        let c = closure(pose), o = eyeCentre(e, pose), q = EyeShape.key(c.shape, c.k)
        let path = EyeShape.path(q, at: o, tall: c.tall)
        let ink = cssColor(e["fill"] ?? "").map { w.repaintBot($0).color } ?? .black
        let t = c.shape == .kilIzi ? EyeShape.crease(c.k) : 0
        var l = ctx
        l.opacity = 1 - t
        l.fill(path, with: .color(ink))
        guard t > 0 else { return }
        var g = ctx
        g.opacity = 0.8 * t
        g.fill(path, with: .color(w.repaintBot(Self.shade).color))
        var lip = ctx
        lip.opacity = 0.42 * t
        lip.addFilter(.blur(radius: 0.35))
        lip.stroke(EyeShape.lip(q, at: o), with: .color(w.repaintBot(Self.gloss).color), style: StrokeStyle(lineWidth: 0.7, lineCap: .round))
    }

    /// The catch light: it rides the held lid and the eye's path clips it (a blink covers it, never switches it off).
    private static func drawCatch(_ e: [String: String], pose: BotPose, world w: World, in ctx: inout GraphicsContext) {
        let c = closure(pose), side = e["class"] == "cl" ? "el" : "er"
        guard let eye = Tokens.Bot.elements.first(where: { $0["class"] == side }) else { return }
        let o = eyeCentre(eye, pose), cl = EyeShape.catchLight(c.shape, k: c.k, kh: c.kh)
        guard cl.r > 0.01 else { return }
        let x = num(e, "cx") + pose.gazeX * 5, y = o.y + cl.dy * c.tall
        var l = ctx
        l.clip(to: EyeShape.path(EyeShape.key(c.shape, c.k), at: o, tall: c.tall))
        l.opacity = cl.opacity
        if let col = cssColor(e["fill"] ?? "") {
            l.fill(Path(ellipseIn: CGRect(x: x - cl.r, y: y - cl.r, width: 2 * cl.r, height: 2 * cl.r)), with: .color(w.repaintBot(col).color))
        }
    }

    /// The prototype bot's shade and gloss (eyes.html --bot-shade, --bot-gloss), repainted per world.
    private static let shade = RGBA(0x8c, 0x42, 0x2c, 1), gloss = RGBA(0xff, 0xfa, 0xf2, 1)

    static func num(_ e: [String: String], _ k: String) -> CGFloat { CGFloat(Double(e[k] ?? "") ?? 0) }

    static func draw(_ e: [String: String], world w: World, in ctx: inout GraphicsContext) {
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
            l.fill(path, with: MarkDrawing.shading(.gradient(id), box: path.boundingRect, area: w.marks[.okul], world: w))
        } else if let c = cssColor(fill) {
            l.fill(path, with: .color(w.repaintBot(c).color))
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
    @Environment(\.world) private var world

    var body: some View {
        GeometryReader { geo in
            let g = Tokens.Surfaces.homeFade.mask.first.map {
                PlateGeometry.gradient($0.stops, ray: geo.size.height, area: world.palette.fg, world: world, fontSize: Tokens.TypeScale.body)
            } ?? Gradient(colors: [.black])
            LinearGradient(gradient: g, startPoint: .top, endPoint: .bottom)
        }
    }
}
