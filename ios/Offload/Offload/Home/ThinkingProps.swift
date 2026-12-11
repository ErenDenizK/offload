import SwiftUI
import Observation
import os

/// The bot's thinking state, round 6 (sketches/bot_reactions/round6.html, NOTES.md "Round 6"), behind `-thinkingProps`.
/// Feeling: while he waits he sees that the bot is on it, calmly; never a spinner, never a show.
///
/// One wait from his speech's end to the answer: 0 s the existing nod (BotCue, played by AppModel), 0.36 s the think
/// pose with a slow sway, 0.6 s the clay cloud above the head, 1.2 s one prop chosen once (the magnifier when the first
/// tool name is a read, otherwise the laptop), 6 s a cup of coffee beside the laptop (§95: most real waits are about
/// 2 s, so the props must come early to be seen). The answer is never held back: the bot puts the props away as its
/// line comes in (about 0.3 s); a prop that has begun to arrive finishes arriving first (at most 0.4 s), so it never
/// flickers. Reduce Motion: one still pose, no cloud, no prop.
///
/// The lead's layout (e), 2026-12-10: the prop lands in the bot's own column, just BELOW it and in front of it (the
/// lyric beside the bot never moves); it comes out from behind the ball along one flat arc turned downward and goes
/// back the same way, on the same spring. The bot's own drawing units are the sketch's (the same clay ball, viewBox
/// 100, foot at 50, 96), so every number below is the sketch's unless marked as the column's.
@MainActor final class ThinkingWait {
    // MARK: The flag and the first tool

    /// On by default in debug builds (lead, 2026-12-10), off with the developer switch or `-noThinkingProps`; always
    /// off in a release build until Eren's verdict.
    static let enabledKey = "debug.thinkingProps"
    static var enabled: Bool {
        #if DEBUG
        let a = ProcessInfo.processInfo.arguments
        if a.contains("-noThinkingProps") { return false }
        return a.contains("-thinkingProps") || (UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true)
        #else
        false
        #endif
    }
    /// The wait running now, so the agent's first streamed tool name can reach it.
    static weak var current: ThinkingWait?
    static func firstTool(_ name: String) { current?.firstTool(name) }

    enum Prop { case laptop, lens, cup }
    /// Stage 2's prop by the first tool name: a read looks something up (the magnifier); anything else, or no name, works.
    static func prop(forTool name: String?) -> Prop { ["view", "thing"].contains(name ?? "") ? .lens : .laptop }

    // MARK: Trigger table and geometry (round 6 NOTES)

    enum TH { static let pose = 0.36, cloud = 0.6, second = 1.0, coffee = 6.0 }   // lead: the laptop leaves at 1.2 (second + 0.2), lit by ~1.7
    /// §95: an arriving prop lands within `arrive` s; a started arrival is never turned back before it.
    static let arrive = 0.4
    /// The column's landing (the lead's option e): how far below the foot the prop's floor is, and its x.
    enum Column {
        /// The floor under the bot, in bot units below its foot line (96): the laptop's open lid stays clear of the ball.
        static let floorDrop = 74.0
        /// The arc's sideways bulge (toward the screen edge, away from the lyric) at mid-flight.
        static let bulge = -14.0
        /// The laptop open is about the bot's own width (lead, second pass): it reads as a laptop on the dark ground.
        static let scale = 1.15
        /// The gaze down to a prop is this much deeper than the sketch's: at the app's size the sketch's travel reads
        /// as looking forward.
        static let gazeDown = 1.9
    }
    struct Def { let home: CGPoint; let s0: Double; let spot: Double; let spin: Double; let box: (Double, Double, Double, Double) }
    /// home: the stow point behind the ball (bot units); spot: the landing x; box: the outline at scale 1 around the base.
    static let defs: [Prop: Def] = [
        .laptop: Def(home: CGPoint(x: 53, y: 73), s0: 0.7, spot: 58, spin: -12, box: (-44, 36, -40, 4)),
        .lens: Def(home: CGPoint(x: 50, y: 88), s0: 0.64, spot: 48, spin: -8, box: (-25, 25, -72, 2)),
        // §95: the cup lands at the laptop's front right corner, in front of it, clear of his words.
        .cup: Def(home: CGPoint(x: 62, y: 84), s0: 0.5, spot: 116, spin: -10, box: (-10, 13, -17, 1)),
    ]
    /// The sketch draws the laptop 1.5 times its own units.
    nonisolated static let lapK = 1.5
    /// The cup drawn about 40 % of the bot's width (lead, §95 second pass).
    nonisolated static let cupK = 1.6
    nonisolated static var floorY: Double { 96 + Column.floorDrop }

    // MARK: State

    /// Whether the bot's column is free of props (the rows wait for it); observed by the stage.
    @Observable final class Gate { var clear = true }
    let gate = Gate()
    private(set) var answered = false, answeredAt: Double?
    let reduceMotion: Bool
    private var t = 0.0, last: Double?, began: Double?
    private var queue: [(Double, () -> Void)] = []
    private var stage = 0, sway = false, rb = 0.0, tool: String?
    private(set) var chosen: Prop?
    private var poseTaken = false, handedBack = false
    // body channels (the sketch's C): gaze, size, turn (deg), shift and squash, the screen's light on the face
    var gx = PropSpring(0), gy = PropSpring(0), grow = PropSpring(1), rot = PropSpring(0), px = PropSpring(0), py = PropSpring(0), sq = PropSpring(0), glow = PropSpring(0)
    // props
    struct PropState { var u = PropSpring(0, .toss), sq = PropSpring(0, .wob); var landed = false, wantsHome = false, homing = false, front = false
        /// The wait's time when its arrival began (nil: not arriving).
        var since: Double? }
    var lap = PropState(), lens = PropState(), cup = PropState()
    func st(_ p: Prop) -> PropState { switch p { case .laptop: lap; case .lens: lens; case .cup: cup } }
    private func put(_ p: Prop, _ s: PropState) { switch p { case .laptop: lap = s; case .lens: lens = s; case .cup: cup = s } }
    var lidOpen = PropSpring(0), light = PropSpring(0), key = PropSpring(0, .leave), keyIndex = 0
    var lensX = PropSpring(48), lensRot = PropSpring(0)
    var bubble = PropSpring(0), headX = PropSpring(50, .lag), headY = PropSpring(14, .lag)
    private var cloudUp = true, leaveAt = 1.0, leaveK = [Double](repeating: 0, count: 5)
    private let noise: [Double] = { var g = SystemRandomNumberGenerator(); return (0..<64).map { _ in Double.random(in: 0..<1, using: &g) } }()

    init(reduceMotion: Bool, tool: String? = nil) {
        self.reduceMotion = reduceMotion
        #if DEBUG
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-thinkingTool"), i + 1 < a.count { self.tool = a[i + 1] } else { self.tool = tool }
        #else
        self.tool = tool
        #endif
        Self.current = self
        if reduceMotion {
            at(0) { [unowned self] in gx.to(-0.6, .slow); gy.to(-0.8, .slow); rot.to(-3, .slow); grow.to(0.97, .slow) }
            return
        }
        at(TH.pose) { [unowned self] in gx.to(-0.75, .look); gy.to(-0.9, .look); grow.to(0.93, .slow); rot.to(-5, .slow); px.to(-1, .slow) }
        at(TH.pose + 0.5) { [unowned self] in sway = true; rb = -5 }
        at(TH.cloud) { [unowned self] in stageCloud() }
        at(TH.second) { [unowned self] in stageSecond() }
    }

    func firstTool(_ name: String) { if tool == nil { tool = name } }

    // MARK: Cue queue

    private func at(_ dt: Double, _ f: @escaping () -> Void) {
        queue.append((t + dt, f)); queue.sort { $0.0 < $1.0 }
    }

    private func stageCloud() {
        stage = 1
        bubble.to(1, .rise)   // the second reader's (a): the cloud readable within about 0.3 s of its start (was .bub, ~0.9 s)
        at(0.7) { [unowned self] in gx.to(0.45, .slow); gy.to(-1.15, .slow) }
        func look(_ n: Int) {
            at(0) { [unowned self] in
                if n % 2 == 1 { gx.to(0.45, .slow); gy.to(-1.15, .slow) } else { gx.to(-0.55, .slow); gy.to(-0.85, .slow) }
            }
            at(2.4) { look(n + 1) }
        }
        at(2.9) { look(0) }
    }

    private func stageSecond() {
        stage = 2; sway = false; queue = []
        let p = Self.prop(forTool: tool)
        chosen = p
        // eyes go down to where it will land (down-front)
        gx.to(-0.3, .eye); gy.to(0.9, .eye); rot.to(0, .move); grow.to(0.97, .soft)
        at(0.2) { [unowned self] in bring(p) }
        at(TH.coffee - TH.second) { [unowned self] in stageCoffee() }   // queued after the clear above, or it is lost
    }

    private func bring(_ p: Prop) {
        if p == .lens { lensX.snap(Self.defs[.lens]!.spot) }
        rot.to(3.5, .snap); sq.to(0.04, .snap)
        at(0.12) { [unowned self] in
            let now = t
            update(p) { $0.u.to(1, .arrive); $0.wantsHome = false; $0.homing = false; $0.since = now }
            rot.v += -40; sq.v += 0.6; rot.to(0, .heavy); sq.to(0, .move); gx.to(-0.35, .look); gy.to(1.0, .look)
            sq.set(.wob); rot.set(.move); rot.to(0, .heavy)
        }
        // lead: it opens as it lands (was after landing), and the cloud stays until it is down
        at(0.3) { [unowned self] in if p == .laptop { lapIn() } else { lensIn() } }
        at(0.45) { [unowned self] in bubble.to(0, .slow) }
    }

    private func update(_ p: Prop, _ f: (inout PropState) -> Void) { var s = st(p); f(&s); put(p, s) }

    /// §95: at 6 s, a cup arrives beside the open laptop; the bot glances at it and goes back to the screen.
    private func stageCoffee() {
        guard chosen == .laptop, !answered else { return }
        gx.to(0.2, .eye); gy.to(1.0, .eye)
        let now = t
        update(.cup) { $0.u.to(1, .arrive); $0.wantsHome = false; $0.homing = false; $0.since = now }
        at(0.7) { [unowned self] in gx.to(-0.4, .look); gy.to(0.95, .look) }
    }

    private func lapIn() {
        lidOpen.to(1, .heavy)
        at(0.12) { [unowned self] in light.to(1, .soft) }
        at(0.36) { [unowned self] in glow.to(1, .slow); rot.to(-2, .heavy); gx.to(-0.4, .look); gy.to(0.95, .look) }
        at(0.9) { [unowned self] in lapCycle() }
    }
    private func lapCycle() {
        // it reads three lines (eye hops), looks at the keys, four soft key nudges, settles; again
        let reads: [(Double, Double, Double)] = [(0, -0.6, 0.8), (0.3, -0.35, 0.8), (0.55, -0.1, 0.8),
                                                 (0.85, -0.6, 0.95), (1.1, -0.35, 0.95), (1.35, -0.1, 0.95)]
        for r in reads { at(r.0) { [unowned self] in gx.to(r.1, .eye); gy.to(r.2, .eye) } }
        at(1.6) { [unowned self] in gx.to(-0.3, .look); gy.to(1.1, .look); rot.to(-3, .move); px.to(-2, .move) }
        for (i, kt) in [1.9, 2.12, 2.36, 2.52].enumerated() {
            at(kt) { [unowned self] in
                rot.set(.move); rot.v += -22; sq.set(.wob); sq.v += 0.18
                key.v += 10; keyIndex = (i * 5 + Int(t * 3)) % 37; glow.set(.wob); glow.v += -3
            }
        }
        at(2.8) { [unowned self] in rot.to(-2, .soft); px.to(-1, .soft); gx.to(-0.45, .look); gy.to(0.85, .look) }
        at(3.5) { [unowned self] in lapCycle() }
    }

    private func lensIn() {
        lens.sq.v += 1
        at(0.1) { [unowned self] in gx.to(-0.2, .eye); gy.to(1.0, .eye) }
        at(0.35) { [unowned self] in rot.to(-3, .move); py.to(2, .move); gy.to(1.1, .look) }
        at(1.6) { [unowned self] in lensCycle() }
    }
    private func lensCycle() {
        // it searches through the glass: slow looks, one nudge along the floor and back
        at(0) { [unowned self] in gx.to(-0.5, .look); gy.to(1.0, .look) }
        at(0.3) { [unowned self] in sq.set(.wob); sq.v += 0.3 }
        at(1.0) { [unowned self] in lensX.to(40, .slow); lensRot.to(-4, .lag); gx.to(-0.7, .look) }
        at(1.6) { [unowned self] in gx.to(0.1, .look); gy.to(0.9, .look) }
        at(2.4) { [unowned self] in lensX.to(Self.defs[.lens]!.spot, .slow); lensRot.to(3, .lag); gx.to(-0.3, .look) }
        at(3.0) { [unowned self] in lensRot.to(0, .wob) }
        at(3.2) { [unowned self] in gx.to(-0.2, .look); gy.to(1.05, .look) }
        at(4.0) { [unowned self] in lensCycle() }
    }

    /// The answer: whatever runs is let go at once; nothing waits for the exit.
    func answer() {
        guard !answered else { return }
        answered = true; answeredAt = t; queue = []; sway = false
        #if DEBUG
        DevLog.shared.event("thinking-answer", ["at": (t * 100).rounded() / 100, "prop": chosen == nil ? 0 : (chosen == .laptop ? 1 : 2)])
        os_log("thinking-answer at %.2f", t)
        #endif
        if reduceMotion { rot.to(0, .slow); return }
        bubble.to(0, .slow)
        lap.wantsHome = lap.u.x > 0.02 || lap.u.t > 0
        lens.wantsHome = lens.u.x > 0.02 || lens.u.t > 0
        cup.wantsHome = cup.u.x > 0.02 || cup.u.t > 0
        lidOpen.to(0, .snap); light.to(0, .eye)   // §95: put away as the line comes in (was .move / .soft)
        rot.to(0, .move); px.to(0, .roll); glow.to(0, .soft); lensRot.to(0, .wob)
        at(0.06) { [unowned self] in sq.to(-0.045, .snap); py.to(-1.4, .snap) }
        at(0.3) { [unowned self] in sq.to(0.03, .slow); py.to(0.2, .slow) }
        at(0.75) { [unowned self] in sq.to(0, .soft); py.to(0, .soft) }
    }

    /// Nothing is left to draw or move: the bot is the rig's again.
    var finished: Bool {
        answered && [lap, lens, cup].allSatisfy { $0.u.x < 0.01 && $0.u.t == 0 } && bubble.x < 0.01
            && abs(rot.x) < 0.05 && abs(sq.x) < 0.002 && abs(py.x) < 0.02 && abs(px.x) < 0.02
    }

    // MARK: Frame

    func tick(_ now: Double) {
        let dt = min(0.1, last.map { now - $0 } ?? 0); last = now
        t += dt
        while let f = queue.first, f.0 <= t { queue.removeFirst(); f.1() }
        if sway { rot.to(rb + 2.4 * nz(t * 0.33 + 21), .slow) }
        for c in [\ThinkingWait.gx, \.gy, \.grow, \.rot, \.px, \.py, \.sq, \.glow, \.lidOpen, \.light, \.key, \.lensX, \.lensRot, \.bubble, \.headX, \.headY] as [ReferenceWritableKeyPath<ThinkingWait, PropSpring>] {
            self[keyPath: c].step(dt)
        }
        if py.x > 1.6, py.v > 0 { py.x = 1.6; py.v = 0 }
        headX.to(50 + px.x, .lag); headY.to(14 + py.x, .lag)
        lap.u.step(dt); lap.sq.step(dt); lens.u.step(dt); lens.sq.step(dt); cup.u.step(dt); cup.sq.step(dt)
        if cloudUp { for i in 0..<5 { leaveK[i] = sm((max(0, bubble.x) - 0.35 - Double(i) * 0.07) / 0.3) } }
        if bubble.v < -0.05 { if cloudUp { leaveAt = max(0, bubble.x) }; cloudUp = false } else if bubble.v > 0.05 { cloudUp = true }
        for p in [Prop.laptop, .lens, .cup] {
            var s = st(p)
            if !s.landed, s.u.t == 1, s.u.x > 0.97, s.u.v > 0 { s.landed = true; s.sq.v += 2.4 }
            // §95: a started arrival finishes first (it lands, or its `arrive` time passes), so it never flickers.
            let arriving = !s.landed && (s.since.map { t - $0 < Self.arrive } ?? false)
            // in front once it no longer touches the ball (the switch is never seen)
            if s.u.t == 1, !s.front, !overlaps(p, s) { s.front = true }
            if s.wantsHome, !arriving, p != .laptop || lidOpen.x < 0.6 {
                // back behind while it does not touch the ball, then home on the same spring
                if !s.front || !overlaps(p, s) {
                    s.front = false; s.wantsHome = false; s.landed = false; s.homing = true; s.since = nil; s.u.to(0, .stow)
                    rot.set(.move); rot.v += -26; sq.set(.wob); sq.v += 0.3
                }
            }
            if s.homing, s.u.x < 0.06, s.u.v < 0 { s.homing = false; sq.set(.wob); sq.v += 0.5 }
            put(p, s)
        }
        let clear = [lap, lens, cup].allSatisfy { $0.u.x < 0.02 && $0.u.t == 0 }
        if clear != gate.clear { let g = gate; DispatchQueue.main.async { g.clear = clear } }
    }

    /// The rig's pose with the wait's body on it. Before the think pose the rig's own (the nod plays there); after the
    /// answer the gaze and size go back to the rig, which takes them up from where they are.
    func apply(to pose: inout BotPose, rig: BotRig) {
        if !poseTaken {
            guard t >= TH.pose || reduceMotion else { return }
            poseTaken = true; gx.snap(pose.gazeX); gy.snap(pose.gazeY); grow.snap(pose.grow)
            // the cue set the targets an instant ago; take them again from the rig's place
            if reduceMotion { gx.to(-0.6, .slow); gy.to(-0.8, .slow); grow.to(0.97, .slow) }
            else { gx.to(-0.75, .look); gy.to(-0.9, .look); grow.to(0.93, .slow) }
        }
        if !answered {
            pose.gazeX = gx.x; pose.gazeY = gy.x > 0 ? gy.x * Column.gazeDown : gy.x; pose.grow = grow.x
        } else if !handedBack {
            handedBack = true; rig.adopt(gazeX: gx.x, gazeY: gy.x, grow: grow.x)
        }
        let s = sq.x + nz(t * 0.3) * 0.012
        pose.sx *= 1 + s * 0.75; pose.sy *= 1 - s
        pose.rot = rot.x; pose.px = px.x; pose.py = min(py.x, 1.6)
        pose.glow = max(0, min(1, glow.x))
    }

    // MARK: Geometry

    struct Placed: Sendable { let x: Double; let y: Double; let s: Double; let r: Double; let uc: Double }
    func placed(_ p: Prop) -> Placed {
        let d = Self.defs[p]!, u = st(p).u.x, uc = min(1, max(0, u))
        let spot = p == .lens ? lensX.x : d.spot
        let x = d.home.x + (spot - d.home.x) * u + Column.bulge * sin(.pi * uc)
        let y = min(Self.floorY, d.home.y + (Self.floorY - d.home.y) * uc)
        let s = (d.s0 + (1 - d.s0) * sm(uc)) * Column.scale
        return Placed(x: x, y: y, s: s, r: d.spin * sin(.pi * uc), uc: uc)
    }

    private func overlaps(_ p: Prop, _ st: PropState) -> Bool {
        let pp = placed(p), b = Self.defs[p]!.box, k = p == .laptop ? Self.lapK : (p == .cup ? Self.cupK : 1)
        let c = cos(pp.r * .pi / 180), s = sin(pp.r * .pi / 180)
        for i in 0...6 { for j in 0...6 {
            let lx = (b.0 + (b.1 - b.0) * Double(i) / 6) * pp.s * k, ly = (b.2 + (b.3 - b.2) * Double(j) / 6) * pp.s * k
            let x = pp.x + lx * c - ly * s - px.x, y = pp.y + lx * s + ly * c - py.x
            if Self.inBall(x, y) { return true }
        } }
        return false
    }
    /// The ball in its own units: centre line y 61.56, half width 44, 47.56 above and 34.44 below.
    static func inBall(_ x: Double, _ y: Double) -> Bool {
        let cy = 14 + 82 * 0.58, dx = (x - 50) / 44, dy = (y - cy) / (y < cy ? 82 * 0.58 : 82 * 0.42)
        return dx * dx + dy * dy < 1
    }

    func isFront(_ p: Prop) -> Bool { st(p).front }

    /// What one frame draws, taken on the main actor before the canvas renders.
    struct Frame: Sendable {
        var lap: Placed?, lens: Placed?, cup: Placed?, lapFront = false, lensFront = false, cupFront = false
        var lid = 0.0, light = 0.0, key = 0.0, keyIndex = 0, lapSq = 0.0, lensSq = 0.0, lensRot = 0.0, glint = 0.0
        var cloud: [Puff] = [], cloudOpacity = 0.0, cloudCentre = CGPoint.zero
        /// The wait's own clock (s), for the recordings' `-thinkingClock` label; nil once answered.
        var clock: Double?, answeredAt: Double?
    }
    func frame() -> Frame {
        var f = Frame()
        if visible(.laptop) { f.lap = placed(.laptop) }
        if visible(.lens) { f.lens = placed(.lens) }
        if visible(.cup) { f.cup = placed(.cup) }
        f.lapFront = lap.front; f.lensFront = lens.front; f.cupFront = cup.front
        f.lid = lidOpen.x; f.light = light.x; f.key = key.x; f.keyIndex = keyIndex; f.lapSq = lap.sq.x; f.lensSq = lens.sq.x
        f.lensRot = lensRot.x; f.glint = nz(t * 0.5 + 30); f.clock = t; f.answeredAt = answeredAt
        if let c = cloud() { f.cloud = c.puffs; f.cloudOpacity = c.opacity; f.cloudCentre = c.centre }
        return f
    }
    func visible(_ p: Prop) -> Bool { let s = st(p); return s.u.x > 0.012 || s.u.t > 0 }

    // MARK: Cloud

    struct Puff: Sendable { let x: Double; let y: Double; let r: Double }
    static let lobes: [(Double, Double, Double)] = [(-10, 2, 8), (0, -3.5, 10), (10, 1, 8), (4, 5.5, 7), (-5, 6, 6.5)]
    /// The clay cloud (round 5): puffs rise from the head and gather, bubbles keep joining; it leaves as one whole.
    func cloud() -> (puffs: [Puff], opacity: Double, centre: CGPoint)? {
        let ba = max(0, bubble.x)
        guard ba > 0.01 else { return nil }
        let hx = headX.x, hy = headY.x
        let up = cloudUp ? 0 : (1 - min(1, ba / max(0.01, leaveAt))) * 10
        let cx = hx + 16 + nz(t * 0.2 + 3) * 3, cy = hy - 27 - up, CK = 1.22
        var out: [Puff] = []
        for (i, v) in [(0.0, 0.5, 3.2), (0.16, 0.62, 2.4)].enumerated() {
            let k = cloudUp ? min(1, max(0, (ba - v.0) / (v.1 - v.0))) : 1, vis = cloudUp && ba < v.1 + 0.12
            let x = hx + 4 + (cx - hx - 4) * sm(k), y = hy - 3 + (cy - hy + 3) * sm(k)
            let r = vis ? v.2 * (0.4 + 0.6 * k) * min(1, max(0, (v.1 + 0.12 - ba) * 8)) : 0
            if r > 0 { out.append(Puff(x: x + nz(t + Double(i)), y: y, r: r)) }
        }
        var join = 0.0
        for i in 0..<2 {
            let ph = (t * 0.52 + Double(i) * 0.5).truncatingRemainder(dividingBy: 1), on = cloudUp && ba > 0.9
            let x = hx + 2 + (cx - 4 - hx - 2) * sm(ph) + sin(ph * 6 + Double(i)) * 1.6, y = hy - 1 + (cy + 8 - hy + 1) * ph
            if on { out.append(Puff(x: x, y: y, r: 1.2 + 1.3 * sin(.pi * min(1, ph * 1.15)))) }
            if on, ph > 0.85 { join = max(join, (ph - 0.85) / 0.15) }
        }
        let g = cloudUp ? 1 : min(1, max(0, ba / max(0.01, leaveAt))), kOut = 0.55 + 0.45 * sm(g)
        for (i, L) in Self.lobes.enumerated() {
            let di = Double(i)
            let k = cloudUp ? sm((ba - 0.35 - di * 0.07) / 0.3) : leaveK[i] * kOut
            let r = L.2 * CK * k * (1 + 0.12 * nz(t * 0.5 + di * 3) + (i == 4 || i == 1 ? 0.06 * sin(.pi * join) : 0))
            let x = cx + (L.0 * CK * (1 + 0.06 * nz(t * 0.4 + di)) + nz(t * 0.35 + di * 5) * 1.3) * kOut
            let y = cy + (L.1 * CK + nz(t * 0.3 + di * 7) * 1.1) * kOut
            if r > 0 { out.append(Puff(x: x, y: y, r: r)) }
        }
        return (out, cloudUp ? 1 : sm(g * 1.25), CGPoint(x: cx, y: cy))
    }

    // MARK: Helpers

    func nz(_ x: Double) -> Double {
        func n(_ x: Double) -> Double {
            let i = Int(floor(x)), f = x - floor(x), u = f * f * (3 - 2 * f)
            return noise[i & 63] * (1 - u) + noise[(i + 1) & 63] * u
        }
        return (n(x) * 0.67 + n(x * 2.1 + 17) * 0.33) * 2 - 1
    }
    var time: Double { t }
}

func sm(_ x: Double) -> Double { let x = max(0, min(1, x)); return x * x * (3 - 2 * x) }

/// The skeleton's spring (round 6 SP): k = (2π/d)², c = 4π(1−bounce)/d, stepped at 1/240 s.
struct PropSpring {
    enum Name {
        case eye, look, move, glide, soft, slow, heavy, leave, wob, snap, hop, carry, lag, roll, bub, rise, toss, arrive, stow
        var db: (Double, Double) {
            switch self {
            case .eye: (0.15, 0); case .look: (0.34, 0); case .move: (0.42, 0.1); case .glide: (0.5, 0.06); case .soft: (0.6, 0)
            case .slow: (1.0, 0); case .heavy: (0.55, 0.2); case .leave: (0.42, 0); case .wob: (0.5, 0.34); case .snap: (0.2, 0.05)
            case .hop: (0.34, 0); case .carry: (0.2, 0.12); case .lag: (0.32, 0.3); case .roll: (0.95, 0.1); case .bub: (1.4, 0.1); case .rise: (0.5, 0.1)
            case .toss: (0.7, 0.2); case .arrive: (0.5, 0.15); case .stow: (0.22, 0.05)   // §95: away within ~0.25 s, before the bot leaves for the line
            }
        }
    }
    var x: Double, t: Double, v = 0.0, k = 0.0, c = 0.0
    init(_ x: Double, _ n: Name = .soft) { self.x = x; t = x; set(n) }
    mutating func set(_ n: Name) { let (d, b) = n.db; k = pow(2 * .pi / d, 2); c = 4 * .pi * (1 - b) / d }
    mutating func to(_ t: Double, _ n: Name? = nil) { self.t = t; if let n { set(n) } }
    mutating func snap(_ x: Double) { self.x = x; t = x; v = 0 }
    mutating func step(_ dt: Double) {
        var s = dt
        while s > 1e-7 { let h = min(1.0 / 240, s), a = -k * (x - t) - c * v; v += a * h; x += v * h; s -= h }
    }
}

// MARK: Drawing

/// The props and the cloud, drawn in the bot's own units (viewBox 100) in the same context as the ball. Colours are the
/// world's (no new palette): the laptop in the room's plum surfaces with a cream screen; the magnifier and the cloud in
/// the cream clay.
enum ThinkingDrawing {
    static func shadow(_ ctx: inout GraphicsContext, x: Double, rx: Double, opacity: Double) {
        guard opacity > 0.01 else { return }
        var l = ctx; l.opacity = opacity
        let r = CGRect(x: x - rx, y: ThinkingWait.floorY - 3, width: 2 * rx, height: 6)
        l.fill(Path(ellipseIn: r), with: .radialGradient(Gradient(colors: [Color(.sRGB, red: 0.03, green: 0.016, blue: 0.055, opacity: 0.62), .clear]),
                                                         center: CGPoint(x: r.midX, y: r.midY), startRadius: 0, endRadius: rx))
    }

    static func props(_ w: ThinkingWait.Frame, front: Bool, in ctx: inout GraphicsContext, world: World) {
        if let p = w.lap, w.lapFront == front { laptop(w, p, in: &ctx, world: world) }
        if let p = w.lens, w.lensFront == front { lens(w, p, in: &ctx, world: world) }
        if let p = w.cup, w.cupFront == front { cup(w, p, in: &ctx, world: world) }
    }

    // Laptop (sketch LAPD, three-quarter view, only moving in the plane)
    static let H1 = CGPoint(x: -28, y: -8), H2 = CGPoint(x: -19, y: -14.8), F1 = CGPoint(x: 14, y: -3), F2 = CGPoint(x: 23, y: -9.8)
    static let th = 3.4, openVec = CGPoint(x: -10, y: -30)
    static func dP(_ u: Double, _ v: Double) -> CGPoint {
        CGPoint(x: H1.x + (F1.x - H1.x) * u + (H2.x - H1.x) * v, y: H1.y + (F1.y - H1.y) * u + (H2.y - H1.y) * v)
    }
    static func quad(_ u0: Double, _ u1: Double, _ v0: Double, _ v1: Double) -> [CGPoint] { [dP(u0, v0), dP(u0, v1), dP(u1, v1), dP(u1, v0)] }
    static let keys: [[CGPoint]] = {
        var out: [[CGPoint]] = []
        for r in 0..<5 {
            let u0 = 0.08 + Double(r) * 0.092, u1 = u0 + 0.07
            let widths: [Double] = r < 4 ? [1, 1, 1, 1, 1, 1, 1] : [1, 1, 3.4, 1, 1]
            let tot = widths.reduce(0, +), gap = 0.022, span = 0.84 - gap * Double(widths.count - 1)
            var v = 0.08
            for wd in widths { let dv = span * wd / tot; out.append(quad(u0, u1, v, v + dv)); v += dv + gap }
        }
        return out
    }()
    static let pad = quad(0.6, 0.86, 0.3, 0.7)
    static func poly(_ pts: [CGPoint]) -> Path { var p = Path(); p.addLines(pts); p.closeSubpath(); return p }
    static func add(_ a: CGPoint, _ b: CGPoint) -> CGPoint { CGPoint(x: a.x + b.x, y: a.y + b.y) }
    static func lerp(_ a: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) }

    static func laptop(_ w: ThinkingWait.Frame, _ pp: ThinkingWait.Placed, in ctx: inout GraphicsContext, world: World) {
        let P = world.palette, op = min(1.12, max(0, w.lid)), ph = op * .pi / 2
        let ks = ThinkingWait.lapK * pp.s
        shadow(&ctx, x: pp.x, rx: 40 * pp.s, opacity: min(1, pp.uc * 4) * min(1, max(0, 1 - (ThinkingWait.floorY - pp.y) / 22)) * 0.9)
        var l = ctx
        // The bot's column only: the light fades out between x 62 and 100 (bot units), so the beam never lights his words.
        l.clipToLayer { m in
            m.fill(Path(CGRect(x: -400, y: -400, width: 500, height: 1000)),
                   with: .linearGradient(Gradient(stops: [.init(color: .white, location: 0), .init(color: .white, location: 0.924), .init(color: .clear, location: 1)]),
                                         startPoint: CGPoint(x: -400, y: 0), endPoint: CGPoint(x: 100, y: 0)))
        }
        l.translateBy(x: pp.x, y: pp.y); l.rotate(by: .degrees(pp.r))
        l.scaleBy(x: ks * (1 + w.lapSq * 0.03), y: ks * (1 - w.lapSq * 0.05))
        // the sketch's lighter plum (hi / mid / lo), made from the world's own surfaces lifted toward fg4
        let plum = Gradient(colors: [P.surface3.mix(P.fg4, 0.6).color, P.surface3.mix(P.fg4, 0.35).color, P.surface3.mix(P.ink, 0.1).color])
        let shellG = GraphicsContext.Shading.linearGradient(plum, startPoint: CGPoint(x: -28, y: -20), endPoint: CGPoint(x: 23, y: 4))
        l.fill(poly([H1, F1, add(F1, CGPoint(x: 0, y: th)), add(H1, CGPoint(x: 0, y: th))]), with: shellG)
        l.fill(poly([F1, F2, add(F2, CGPoint(x: 0, y: th)), add(F1, CGPoint(x: 0, y: th))]), with: .color(P.surface3.mix(P.ink, 0.25).color))
        l.fill(poly([H1, F1, F2, H2]), with: .linearGradient(Gradient(colors: [P.surface3.mix(P.fg4, 0.5).color, P.surface3.mix(P.fg4, 0.3).color]),
                                                             startPoint: CGPoint(x: -28, y: -3), endPoint: CGPoint(x: 23, y: -15)))
        var edge = Path(); edge.addLines([H1, F1, F2]); l.stroke(edge, with: .color(P.fg.color.opacity(0.16)), lineWidth: 0.5)
        let kd = min(1, max(0, w.key / 4)), ki = w.keyIndex % keys.count
        for (i, k) in keys.enumerated() {
            let on = i == ki ? kd : 0
            var kk = l; if on > 0 { kk.translateBy(x: 0, y: on * 0.6) }
            kk.fill(poly(k), with: .color(P.surface3.mix(P.ink, 0.3).mix(world.cream.mid, on * 0.55).color))
            var top = Path(); top.addLines([k[0], k[1]]); kk.stroke(top, with: .color(P.fg.color.opacity(0.13)), lineWidth: 0.35)
        }
        l.fill(poly(pad), with: .color(P.surface3.mix(P.fg4, 0.42).color))
        // the lid unfolds about its hinge
        let cvec = CGPoint(x: (F1.x - H1.x) * 0.95, y: (F1.y - H1.y) * 0.95 - 1.5)
        let vec = CGPoint(x: cvec.x * cos(ph) + openVec.x * sin(ph), y: cvec.y * cos(ph) + openVec.y * sin(ph))
        let A1 = H1, A2 = H2, B1 = add(A1, vec), B2 = add(A2, vec), o = CGPoint(x: -1.2, y: 0.4)
        l.fill(poly([add(A1, o), add(A2, o), add(B2, o), add(B1, o)]), with: .color(P.ink.mix(P.surface2, 0.35).color))
        l.fill(poly([A1, A2, B2, B1]), with: shellG)
        let S0 = [lerp(A1, B1, 0.08), lerp(A2, B2, 0.08), lerp(A2, B2, 0.93), lerp(A1, B1, 0.93)]
        let mid = lerp(S0[0], S0[2], 0.5), S = S0.map { lerp($0, mid, 0.1) }
        var sc = l; sc.opacity = min(1, max(0, (op - 0.25) * 3)); sc.fill(poly(S), with: .color(P.ink.color))
        let li = w.light * min(1, max(0, (op - 0.3) * 3))
        if li > 0.01 {
            var lit = l; lit.opacity = min(1, li * (0.9 + 0.3 * kd))
            lit.fill(poly(S), with: .radialGradient(Gradient(colors: [world.cream.top.color, world.cream.mid.color, world.cream.low.color]),
                                                    center: lerp(S[0], S[2], 0.45), startRadius: 0, endRadius: 22))
            var beam = l; beam.opacity = li * 0.28 * (1 + kd * 0.6); beam.addFilter(.blur(radius: 2.4)); beam.blendMode = .screen
            beam.fill(poly([S[1], S[2], CGPoint(x: 40, y: -52), CGPoint(x: 20, y: -30)]), with: .color(world.cream.top.color))
        }
        var hinge = Path(); hinge.move(to: H1); hinge.addLine(to: H2)
        l.stroke(hinge, with: .color(P.ink.color), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
    }

    // Magnifier (sketch lens: a foot, a stem, a ring; it stands on its foot)
    static let lensR = 20.0, lensL = 47.0
    static func lens(_ w: ThinkingWait.Frame, _ pp: ThinkingWait.Placed, in ctx: inout GraphicsContext, world: World) {
        let C = world.cream, ro = lensR + 4.4
        shadow(&ctx, x: pp.x, rx: 20 * pp.s, opacity: min(1, pp.uc * 4) * min(1, max(0, 1 - (ThinkingWait.floorY - pp.y) / 22)) * 0.9)
        var l = ctx
        l.translateBy(x: pp.x, y: pp.y); l.rotate(by: .degrees(pp.r + w.lensRot))
        l.scaleBy(x: pp.s * (1 + w.lensSq * 0.03), y: pp.s * (1 - w.lensSq * 0.05))
        let sand = Gradient(colors: [C.top.color, C.mid.color, C.low.color]), side = Gradient(colors: [C.low.color, C.top.color, C.mid.color])
        var base = Path()
        base.move(to: CGPoint(x: -13, y: -2.2)); base.addLine(to: CGPoint(x: -13, y: -1.4))
        base.addCurve(to: CGPoint(x: 13, y: -1.4), control1: CGPoint(x: -13, y: 0.6), control2: CGPoint(x: 13, y: 0.6))
        base.addLine(to: CGPoint(x: 13, y: -2.2)); base.closeSubpath()
        l.fill(base, with: .linearGradient(side, startPoint: CGPoint(x: -13, y: 0), endPoint: CGPoint(x: 13, y: 0)))
        l.fill(Path(ellipseIn: CGRect(x: -13, y: -5.2, width: 26, height: 6)), with: .radialGradient(sand, center: CGPoint(x: -4, y: -4.5), startRadius: 0, endRadius: 20))
        let stemTop = lensL - ro - 4.6
        l.fill(poly([CGPoint(x: -3.2, y: -2.6), CGPoint(x: -2.4, y: -stemTop), CGPoint(x: 2.4, y: -stemTop), CGPoint(x: 3.2, y: -2.6)]),
               with: .linearGradient(side, startPoint: CGPoint(x: -3.2, y: 0), endPoint: CGPoint(x: 3.2, y: 0)))
        l.fill(Path(roundedRect: CGRect(x: -5.6, y: -(lensL - ro + 0.4), width: 11.2, height: 5.4), cornerRadius: 2), with: .radialGradient(sand, center: CGPoint(x: -2, y: -(lensL - ro)), startRadius: 0, endRadius: 8))
        let c = CGPoint(x: 0, y: -lensL)
        l.fill(Path(ellipseIn: CGRect(x: c.x - lensR, y: c.y - lensR, width: 2 * lensR, height: 2 * lensR)), with: .color(world.palette.fg.color.opacity(0.13)))
        var ring = Path()
        ring.addEllipse(in: CGRect(x: c.x - ro, y: c.y - ro, width: 2 * ro, height: 2 * ro))
        ring.addEllipse(in: CGRect(x: c.x - lensR, y: c.y - lensR, width: 2 * lensR, height: 2 * lensR))
        l.fill(ring, with: .radialGradient(sand, center: CGPoint(x: c.x - 8, y: c.y - 12), startRadius: 0, endRadius: 36), style: FillStyle(eoFill: true))
        let a0 = (-140 + w.glint * 6) * .pi / 180, gr = lensR - 3.2
        var glint = Path(); glint.addArc(center: c, radius: gr, startAngle: .radians(a0), endAngle: .radians(a0 + 42 * .pi / 180), clockwise: false)
        l.stroke(glint, with: .color(C.top.color.opacity(0.62)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
    }

    /// §95: the coffee, a clay mug in the cream of the bot's world with a handle on the right and two slow wisps.
    static func cup(_ w: ThinkingWait.Frame, _ pp: ThinkingWait.Placed, in ctx: inout GraphicsContext, world: World) {
        let C = world.cream, P = world.palette
        shadow(&ctx, x: pp.x, rx: 12 * ThinkingWait.cupK * pp.s, opacity: min(1, pp.uc * 4) * min(1, max(0, 1 - (ThinkingWait.floorY - pp.y) / 22)) * 0.9)
        var l = ctx
        l.translateBy(x: pp.x, y: pp.y); l.rotate(by: .degrees(pp.r)); l.scaleBy(x: pp.s * ThinkingWait.cupK, y: pp.s * ThinkingWait.cupK)
        let sand = Gradient(colors: [C.top.color, C.mid.color, C.low.color])
        var handle = Path(); handle.addArc(center: CGPoint(x: 7.5, y: -8), radius: 4.2, startAngle: .degrees(-70), endAngle: .degrees(70), clockwise: false)
        l.stroke(handle, with: .color(C.mid.color), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
        var body = Path()
        body.move(to: CGPoint(x: -7.5, y: -15)); body.addLine(to: CGPoint(x: 7.5, y: -15))
        body.addLine(to: CGPoint(x: 6.8, y: -2)); body.addQuadCurve(to: CGPoint(x: -6.8, y: -2), control: CGPoint(x: 0, y: 1.2)); body.closeSubpath()
        l.fill(body, with: .linearGradient(sand, startPoint: CGPoint(x: -7.5, y: -15), endPoint: CGPoint(x: 7.5, y: 0)))
        l.fill(Path(ellipseIn: CGRect(x: -7.5, y: -16.6, width: 15, height: 3.2)), with: .color(C.low.color))
        l.fill(Path(ellipseIn: CGRect(x: -6.2, y: -16.1, width: 12.4, height: 2.3)), with: .color(P.ink.mix(P.surface2, 0.3).color))
        let k = min(1, max(0, (pp.uc - 0.9) * 10))   // the wisps only once it stands
        guard k > 0, let t = w.clock else { return }
        for i in 0..<2 {
            let ph = (t * 0.45 + Double(i) * 0.5).truncatingRemainder(dividingBy: 1), x0 = Double(i) * 4 - 2
            var wisp = Path(); wisp.move(to: CGPoint(x: x0, y: -18 - ph * 4))
            wisp.addCurve(to: CGPoint(x: x0 + 1, y: -28 - ph * 6), control1: CGPoint(x: x0 + 3, y: -21 - ph * 5), control2: CGPoint(x: x0 - 2.5, y: -25 - ph * 5))
            l.stroke(wisp, with: .color(C.top.color.opacity(0.75 * k * sin(.pi * ph))), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
        }
    }

    #if DEBUG
    static let showsClock = ProcessInfo.processInfo.arguments.contains("-thinkingClock")
    /// The recordings' label: the wait's own time, and when the answer came.
    static func clock(_ f: ThinkingWait.Frame, in ctx: inout GraphicsContext) {
        guard showsClock, let t = f.clock else { return }
        let s = String(format: "%.2f s", t) + (f.answeredAt.map { String(format: " · cevap %.2f", $0) } ?? "")
        ctx.draw(Text(verbatim: s).font(.system(size: 18, weight: .semibold).monospacedDigit()).foregroundColor(.white.opacity(0.85)),
                 at: CGPoint(x: 50, y: -46), anchor: .center)
    }
    #endif

    static func cloud(_ cl: ThinkingWait.Frame, in ctx: inout GraphicsContext, world: World) {
        guard !cl.cloud.isEmpty else { return }
        var l = ctx; l.opacity = cl.cloudOpacity
        let C = world.cream, g = Gradient(stops: [.init(color: C.top.color, location: 0), .init(color: C.mid.color, location: 0.6), .init(color: C.low.color, location: 1)])
        let shading = GraphicsContext.Shading.radialGradient(g, center: CGPoint(x: cl.cloudCentre.x - 8, y: cl.cloudCentre.y - 9), startRadius: 0, endRadius: 32)
        for p in cl.cloud { l.fill(Path(ellipseIn: CGRect(x: p.x - p.r, y: p.y - p.r, width: 2 * p.r, height: 2 * p.r)), with: shading) }
    }

    /// The screen's light on the bot's face (laptop open), inside the ball, from below-front.
    static func faceLight(_ glow: Double, in ctx: inout GraphicsContext, world: World) {
        guard glow > 0.01 else { return }
        var l = ctx
        l.clip(to: SVGPath.path(Tokens.Bot.elements.first { $0["class"] == "o-rig-shape" }?["d"] ?? ""))
        l.opacity = min(1, glow) * 0.85; l.blendMode = .screen   // the sketch's face light (glow × .85)
        let r = CGRect(x: 16, y: 58, width: 68, height: 50)
        l.fill(Path(ellipseIn: r), with: .radialGradient(Gradient(colors: [world.cream.top.color.opacity(0.95), .clear]),
                                                        center: CGPoint(x: r.midX, y: r.maxY - 6), startRadius: 0, endRadius: 38))
    }
}
