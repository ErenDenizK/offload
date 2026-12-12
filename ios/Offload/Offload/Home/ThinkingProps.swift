import SwiftUI
import Observation
import os

/// The bot's thinking state, round 7 placement B (sketches/bot_reactions/round7.html, NOTES.md "Round 7"; §96, §97 and
/// its addendum T131), on by default in debug builds.
/// Feeling: while he waits the bot sits at its own little desk, the laptop in front of it and its face lit by the
/// screen; busy and calm, nothing reaches his words.
///
/// One wait from his speech's end to the answer: 0 s the existing nod (BotCue, played by AppModel), 0.36 s the think
/// pose with a slow sway, 0.6 s the clay cloud above the head, 1.2 s one prop chosen once (the magnifier when the first
/// tool name is a read, otherwise the laptop), 6 s a cup of coffee (§95: most real waits are about 2 s, so the props
/// come early). The answer is never held back: the props go away as its line comes in (about 0.3 s); an arrival that
/// has begun lands first (at most 0.4 s), so nothing flickers. Reduce Motion: one still pose, no travel, no cloud; at
/// 1.2 s the laptop is simply there (a short fade), and it fades at the answer.
///
/// Placement B: the props stand in front of the bot, on its diagonal toward the inside of the screen ("hep içeri
/// bakar"): the laptop seen from behind with its screen turned toward the bot, the cup at its trailing side. `side`
/// says which way is inward: +1 when the bot sits at the screen's left (the stage), −1 at its right (the home), where
/// the whole set is mirrored, gaze and lean with it. Every prop starts hidden behind the ball, slides forward from
/// behind its lower edge (the tall magnifier goes over the head) and goes back the same way; it is drawn in front of
/// the ball only while it does not touch it, so the switch is never seen.
///
/// All numbers are the sketch's, in the bot's own units (viewBox 100, foot at 50, 96, x right, y down), stored for the
/// unmirrored set; the drawing mirrors about x = 50.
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

    enum Prop: CaseIterable, Sendable { case laptop, lens, cup }
    /// The second stage's prop by the first tool name: a read looks something up (the magnifier); anything else works.
    static func prop(forTool name: String?) -> Prop { ["view", "thing"].contains(name ?? "") ? .lens : .laptop }

    // MARK: Trigger table and placement (round 7 NOTES)

    enum TH { static let pose = 0.36, cloud = 0.6, second = 1.0, launch = 1.2, coffee = 6.0 }
    /// §95: an arriving prop lands within `arrive` s; a started arrival is never turned back before it.
    static let arrive = 0.4

    /// One placement, as offsets from the foot (bot units). lap: the hinge's centre and how far its screen turns toward
    /// the bot; cup: its base, `flip` puts the handle on the far side; lens: its foot. `bul`: the path's sideways bow.
    /// look: where the eyes go for each prop (gaze x, or x and y for the cup); lean: the body's tilt over the magnifier.
    struct Placement: Sendable {
        let lap: (x: Double, y: Double, turn: Double, bul: Double)
        let cup: (x: Double, y: Double, flip: Bool, bul: Double)
        let lens: (x: Double, y: Double)
        let look: (lap: Double, cup: (Double, Double), lens: Double)
        let lean: Double
    }
    nonisolated static let placeA = Placement(lap: (3, 24, 0.08, 6), cup: (40, 38, false, 10), lens: (14, 17), look: (0.05, (0.8, 1), 0.25), lean: 3)
    nonisolated static let placeB = Placement(lap: (20, 23, 0.30, 10), cup: (-20, 40, true, -8), lens: (28, 16), look: (0.42, (-0.7, 1), 0.8), lean: 6)
    /// Eren's choice (T131): B, the diagonal. A stays one constant away.
    nonisolated static let place = placeB
    /// The home (§97, at rest, the bot in the bottom-right corner, mirrored): B's laptop; the cup alone, where it stands
    /// clear of the ball and above the screen's bottom edge (B's spot is 27 pt below the foot; the corner has 24).
    nonisolated static let placeHome = Placement(lap: placeB.lap, cup: (42, 30, true, 10), lens: placeB.lens, look: (0.42, (0.9, 0.9), 0.8), lean: 6)
    /// The stow points behind the ball (the ball hides each whole there; nothing scales).
    nonisolated static let stow: [Prop: CGPoint] = [.laptop: CGPoint(x: 1, y: -30), .cup: CGPoint(x: 0, y: -12), .lens: CGPoint(x: 0, y: -3)]
    /// From this far along its path the prop is clear of the ball and may go in front.
    nonisolated static let clearU: [Prop: Double] = [.laptop: 0.72, .cup: 0.7, .lens: 0.4]
    /// The laptop seen from behind: half width, depth, base, floor foreshortening, verticals, opening (deg).
    enum Lap { static let w2 = 34.0, depth = 52.0, th = 3.4, fore = 0.42, vert = 0.9, open = 98.0 }
    nonisolated static let cupK = 1.75
    nonisolated static let lensR = 17.0, lensL = 52.0, lensRing = 4.4
    nonisolated static let foot = CGPoint(x: 50, y: 96)

    /// The box a landed prop takes, in bot units (mirrored by side): the laptop with its lid fully open, the cup with
    /// its handle and its steam, the magnifier on its stem. The home keeps an idle prop off text with it (§97).
    nonisolated static func reach(_ p: Prop, place P: Placement, side: Double) -> CGRect {
        let f = foot
        var pts: [CGPoint]
        switch p {
        case .laptop:
            let h = CGPoint(x: f.x + P.lap.x, y: f.y + P.lap.y), g = lapGeom(turn: P.lap.turn, open: 1.1, wob: 0)
            pts = [g.A0, g.B0, g.A1, g.B1, g.A2, g.B2, g.At, g.Bt, g.A3].map { CGPoint(x: h.x + $0.x, y: h.y + $0.y) }
        case .cup:
            let b = CGPoint(x: f.x + P.cup.x, y: f.y + P.cup.y), K = cupK, hx = P.cup.flip ? 17.0 : -17
            pts = [CGPoint(x: b.x - 10.5 * K, y: b.y), CGPoint(x: b.x + 10.5 * K, y: b.y - 20.4 * K - 24),
                   CGPoint(x: b.x + hx * K, y: b.y)]
        case .lens:
            let b = CGPoint(x: f.x + P.lens.x, y: f.y + P.lens.y), R = lensR + lensRing
            pts = [CGPoint(x: b.x - R - 13, y: b.y), CGPoint(x: b.x + R + 13, y: b.y - lensL - R)]
        }
        if side < 0 { pts = pts.map { CGPoint(x: 100 - $0.x, y: $0.y) } }
        let xs = pts.map(\.x), ys = pts.map(\.y)
        return CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
    }

    /// Each prop's path: a cubic from its stow point to its spot (the low ones forward from behind the ball's lower
    /// edge, the magnifier over the head).
    nonisolated static func paths(_ P: Placement) -> [Prop: [CGPoint]] {
        let f = foot
        func path(_ k: Prop) -> [CGPoint] {
            let s0 = stow[k]!, s = CGPoint(x: f.x + s0.x + (k == .laptop ? P.lap.turn * 23 : 0), y: f.y + s0.y)
            switch k {
            case .laptop:
                let e = CGPoint(x: f.x + P.lap.x, y: f.y + P.lap.y)
                return [s, CGPoint(x: s.x + P.lap.bul, y: s.y + 16), CGPoint(x: e.x + P.lap.bul / 2, y: e.y - 14), e]
            case .cup:
                let e = CGPoint(x: f.x + P.cup.x, y: f.y + P.cup.y)
                return [s, CGPoint(x: s.x + P.cup.bul, y: s.y + 16), CGPoint(x: e.x + P.cup.bul / 2, y: e.y - 14), e]
            case .lens:
                let e = CGPoint(x: f.x + P.lens.x, y: f.y + P.lens.y)
                return [s, CGPoint(x: s.x - 6, y: f.y - 132), CGPoint(x: e.x - 4, y: f.y - 132), e]
            }
        }
        return [.laptop: path(.laptop), .cup: path(.cup), .lens: path(.lens)]
    }

    // MARK: State

    /// Whether the bot's column is free of props (the rows wait for it); observed by the stage.
    @Observable final class Gate { var clear = true }
    let gate = Gate()
    private(set) var answered = false, answeredAt: Double?
    let reduceMotion: Bool
    /// +1: the props on the bot's right (the bot at the screen's left); −1: mirrored.
    let side: Double
    let place: Placement, paths: [Prop: [CGPoint]]
    /// §97: a prop taken out at rest on the home (no cloud, no think pose); nil for a wait.
    let idle: Prop?
    private var t = 0.0, last: Double?
    private var queue: [(Double, () -> Void)] = []
    private var sway = false, rb = 0.0, tool: String?, hold = 0.0
    private(set) var chosen: Prop?
    private var poseTaken = false, handedBack = false
    // the body (the sketch's C), unmirrored: gaze, size, tilt (deg), shift and squash, the eyes' lid, the face light
    var gx = PropSpring(0), gy = PropSpring(0), grow = PropSpring(1), rot = PropSpring(0), px = PropSpring(0), py = PropSpring(0)
    var sq = PropSpring(0), lid = PropSpring(1), glow = PropSpring(0)
    struct PropState {
        var u = PropSpring(0, .slide), sq = PropSpring(0, .wob), fade = PropSpring(0, .fade)
        var landed = false, wantsHome = false, homing = false, front = false
        /// The wait's time when its arrival began (nil: not arriving).
        var since: Double?
    }
    var lap = PropState(), lens = PropState(), cup = PropState()
    func st(_ p: Prop) -> PropState { switch p { case .laptop: lap; case .lens: lens; case .cup: cup } }
    private func put(_ p: Prop, _ s: PropState) { switch p { case .laptop: lap = s; case .lens: lens = s; case .cup: cup = s } }
    private func update(_ p: Prop, _ f: (inout PropState) -> Void) { var s = st(p); f(&s); put(p, s) }
    var lidOpen = PropSpring(0), light = PropSpring(0), key = PropSpring(0, .leave), wantOpen = false, opening = false
    var steam = PropSpring(0), wind = PropSpring(0), lensX = PropSpring(0), lensRot = PropSpring(0)
    var bubble = PropSpring(0), headX = PropSpring(50, .lag), headY = PropSpring(14, .lag)
    private var cloudUp = true, leaveAt = 1.0, leaveK = [Double](repeating: 0, count: 5)
    private let noise: [Double] = { var g = SystemRandomNumberGenerator(); return (0..<64).map { _ in Double.random(in: 0..<1, using: &g) } }()

    init(reduceMotion: Bool, side: Double = 1, tool: String? = nil, idle: Prop? = nil, place: Placement = ThinkingWait.place) {
        self.reduceMotion = reduceMotion
        self.side = side < 0 ? -1 : 1
        self.place = place; self.paths = Self.paths(place); self.idle = idle
        #if DEBUG
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-thinkingTool"), i + 1 < a.count { self.tool = a[i + 1] } else { self.tool = tool }
        #else
        self.tool = tool
        #endif
        if let k = idle {
            // §97: now and then at rest, one prop: the eyes go to its spot, it comes out, the bot uses it a while.
            at(0.1) { [unowned self] in chosen = k; lookAt(k, 0.95, .eye) }
            at(0.3) { [unowned self] in bring(k) }
            return
        }
        Self.current = self
        if reduceMotion {
            at(0) { [unowned self] in gx.to(-0.4, .slow); gy.to(-0.6, .slow); grow.to(0.97, .slow) }
            at(TH.launch) { [unowned self] in
                let k = Self.prop(forTool: self.tool); chosen = k; rmShow(k); lookAt(k, 0.85, .slow)
            }
            return
        }
        at(TH.pose) { [unowned self] in gx.to(-0.75, .look); gy.to(-0.9, .look); grow.to(0.93, .slow); rot.to(-5, .slow); px.to(-1, .slow) }
        at(TH.pose + 0.5) { [unowned self] in sway = true; rb = -5 }
        at(TH.cloud) { [unowned self] in bubble.to(1, .rise) }   // the second reader's (a): readable within ~0.3 s
        at(TH.second) { [unowned self] in stageSecond() }
    }

    func firstTool(_ name: String) { if tool == nil { tool = name } }

    // MARK: Cue queue

    private func at(_ dt: Double, _ f: @escaping () -> Void) {
        queue.append((t + dt, f)); queue.sort { $0.0 < $1.0 }
    }
    /// The eyes' own loop pauses while it glances elsewhere (at the cup).
    private var free: Bool { hold == 0 || t > hold }
    private func lookAt(_ k: Prop, _ y: Double, _ n: PropSpring.Name, dx: Double = 0) {
        let L = place.look
        switch k {
        case .cup: gx.to(L.cup.0, n); gy.to(L.cup.1, n)
        case .laptop: gx.to(L.lap + dx, n); gy.to(y, n)
        case .lens: gx.to(L.lens + dx, n); gy.to(y, n)
        }
    }
    private func kickRot(_ v: Double) { rot.set(.move); rot.v += v }
    private func kickSq(_ v: Double) { sq.set(.wob); sq.v += v }

    private func stageSecond() {
        sway = false; queue = []
        let k = Self.prop(forTool: tool)
        chosen = k
        rot.to(0, .move); grow.to(0.97, .soft); lookAt(k, 0.95, .eye)
        if k == .lens { bubble.to(0, .slow) }   // the magnifier goes over the head: the cloud makes room first
        at(TH.launch - TH.second) { [unowned self] in bring(k) }
        if k == .laptop { at(TH.coffee - TH.second) { [unowned self] in bring(.cup) } }   // queued after the clear above
    }

    /// Out from behind: a small shove of the body sends it along its path; it lands with a squash.
    private func bring(_ k: Prop) {
        guard !answered else { return }
        update(k) { $0.wantsHome = false; $0.homing = false; $0.landed = false }
        if k == .laptop { wantOpen = true; opening = false }
        if k == .cup { steam.snap(0); hold = t + 1.4 }
        rot.to(-2.5, .snap); sq.to(k == .lens ? 0 : 0.05, .snap)
        at(0.1) { [unowned self] in
            let now = t
            update(k) { $0.since = now; $0.u.to(1, k == .lens ? .arc : .slide) }
            rot.v += 22; sq.v += k == .lens ? -0.3 : 0.55; rot.to(0, .heavy); sq.to(0, .move)
            if k == .lens {
                gx.to(-0.1, .look); gy.to(-1.1, .look)
                at(0.3) { [unowned self] in kickSq(0.5) }
                at(0.42) { [unowned self] in lookAt(.lens, 1, .look) }
            } else { lookAt(k, k == .cup ? 1 : 1.05, .look) }
        }
        if k == .laptop { at(0.6) { [unowned self] in bubble.to(0, .slow) } }   // the cloud stays until it is down
        if k == .cup {
            at(0.85) { [unowned self] in kickSq(0.25); wind.to(0.6, .snap) }   // its breath bends the steam
            at(1.05) { [unowned self] in wind.to(0, .slow) }
            if idle == .cup { cupGlances() } else { at(1.3) { [unowned self] in lookAt(.laptop, 0.85, .look) } }
        }
    }

    /// The cup alone (§97): it looks ahead, content, and now and then down at the cup.
    private func cupGlances() {
        at(1.3) { [unowned self] in gx.to(0, .slow); gy.to(0.25, .slow) }
        at(3.6) { [unowned self] in lookAt(.cup, 0, .look) }
        at(4.8) { [unowned self] in cupGlances() }
    }

    private func onLand(_ k: Prop) {
        switch k {
        case .cup: steam.to(1, .slow)
        case .lens:
            at(0.1) { [unowned self] in rot.to(place.lean, .move); sq.to(0.04, .move) }
            at(0.2) { [unowned self] in lookAt(.lens, 0.95, .look) }
            at(1.2) { [unowned self] in lensCycle() }
        case .laptop: break   // it opens once it is in front (never through the bot)
        }
    }

    /// The laptop opens; the screen lights, then the face; then the reading loop.
    private func lapOpen() {
        lidOpen.to(1, .heavy)
        at(0.14) { [unowned self] in light.to(1, .soft) }
        at(0.3) { [unowned self] in glow.to(1, .slow); rot.to(1.5, .heavy); lookAt(.laptop, 0.85, .look) }
        at(0.9) { [unowned self] in lapCycle() }
    }
    private func lapCycle() {
        // it reads three lines twice (eye hops), looks at the keys, four soft key nudges, settles; again
        let reads: [(Double, Double, Double)] = [(0, -0.3, 0.7), (0.3, -0.05, 0.7), (0.55, 0.2, 0.7),
                                                 (0.85, -0.3, 0.82), (1.1, -0.05, 0.82), (1.35, 0.2, 0.82)]
        for r in reads { at(r.0) { [unowned self] in if free { lookAt(.laptop, r.2, .eye, dx: r.1) } } }
        at(1.6) { [unowned self] in if free { lookAt(.laptop, 1.1, .look); sq.to(0.03, .move) } }
        for (i, kt) in [1.9, 2.12, 2.36, 2.52].enumerated() {
            at(kt) { [unowned self] in
                kickSq(0.2); kickRot(i % 2 == 1 ? 6 : -6)
                key.snap(0); key.v += 10; glow.set(.wob); glow.v += -3
            }
        }
        at(2.8) { [unowned self] in sq.to(0, .soft); if free { lookAt(.laptop, 0.78, .look) } }
        at(3.5) { [unowned self] in lapCycle() }
    }

    /// The magnifier stands in front; the bot searches through it, then a small "vay".
    private func lensCycle() {
        let b = place.look.lens, lean = place.lean
        at(0) { [unowned self] in gx.to(b - 0.2, .look); gy.to(0.9, .look) }
        at(0.5) { [unowned self] in lensX.to(-6, .slow); lensRot.to(-3, .lag); gx.to(b - 0.45, .slow); rot.to(lean - 2, .slow) }
        at(1.4) { [unowned self] in lensX.to(0, .slow); lensRot.to(2, .lag); gx.to(b, .slow); rot.to(lean, .slow) }
        at(2.2) { [unowned self] in lensRot.to(0, .wob) }
        at(2.4) { [unowned self] in lid.to(1.14, .snap); sq.to(-0.05, .snap); gy.to(0.95, .eye) }
        at(2.75) { [unowned self] in lid.to(1, .soft); sq.to(0.04, .soft) }
        at(4.0) { [unowned self] in lensCycle() }
    }

    /// Reduce Motion: the prop is simply there (a short fade), already open and lit; it never travels.
    private func rmShow(_ k: Prop) {
        update(k) { $0.u.snap(1); $0.landed = true; $0.front = true; $0.fade.to(1, .fade) }
        if k == .laptop { lidOpen.snap(1); light.snap(1); glow.to(1, .fade) }
    }

    /// The answer: whatever runs is let go at once; nothing waits for the exit.
    func answer() {
        guard !answered else { return }
        answered = true; answeredAt = t; queue = []; sway = false
        #if DEBUG
        DevLog.shared.event("thinking-answer", ["at": (t * 100).rounded() / 100, "prop": chosen == nil ? 0 : (chosen == .laptop ? 1 : 2)])
        os_log("thinking-answer at %.2f", t)
        #endif
        if reduceMotion {
            for p in Prop.allCases { update(p) { $0.fade.to(0, .quick) } }
            light.to(0, .quick); glow.to(0, .quick); rot.to(0, .slow)
            return
        }
        bubble.to(0, .slow)
        for p in Prop.allCases { update(p) { if $0.u.t > 0 || $0.u.x > 0.02 { $0.wantsHome = true } } }
        wantOpen = false; lidOpen.to(0, .shut); light.to(0, .eye)
        steam.to(0, .quick); wind.to(0, .soft); lensX.to(lensX.x, .move); lensRot.to(0, .wob)
        rot.to(0, .move); px.to(0, .move); grow.to(1, .soft); glow.to(0, .quick); lid.to(1, .eye)
        at(0.06) { [unowned self] in sq.to(-0.045, .snap); py.to(-1.4, .snap) }
        at(0.3) { [unowned self] in sq.to(0.03, .slow); py.to(0.2, .slow) }
        at(0.75) { [unowned self] in sq.to(0, .soft); py.to(0, .soft) }
    }

    /// Nothing is left to draw or move: the bot is the rig's again.
    var finished: Bool {
        answered && Prop.allCases.allSatisfy { !visible($0) } && bubble.x < 0.01 && glow.x < 0.01
            && abs(rot.x) < 0.05 && abs(sq.x) < 0.002 && abs(py.x) < 0.02 && abs(px.x) < 0.02
    }

    // MARK: Frame

    func tick(_ now: Double) {
        let dt = min(0.1, last.map { now - $0 } ?? 0); last = now
        t += dt
        while let f = queue.first, f.0 <= t { queue.removeFirst(); f.1() }
        if sway { rot.to(rb + 2.4 * nz(t * 0.33 + 21), .slow) }
        for c in [\ThinkingWait.gx, \.gy, \.grow, \.rot, \.px, \.py, \.sq, \.lid, \.glow, \.lidOpen, \.light, \.key, \.steam, \.wind,
                  \.lensX, \.lensRot, \.bubble, \.headX, \.headY] as [ReferenceWritableKeyPath<ThinkingWait, PropSpring>] {
            self[keyPath: c].step(dt)
        }
        if py.x > 1.6, py.v > 0 { py.x = 1.6; py.v = 0 }
        headX.to(50 + px.x, .lag); headY.to(14 + py.x, .lag)
        for p in Prop.allCases { update(p) { $0.u.step(dt); $0.sq.step(dt); $0.fade.step(dt) } }
        if cloudUp { for i in 0..<5 { leaveK[i] = sm((max(0, bubble.x) - 0.35 - Double(i) * 0.07) / 0.3) } }
        if bubble.v < -0.05 { if cloudUp { leaveAt = max(0, bubble.x) }; cloudUp = false } else if bubble.v > 0.05 { cloudUp = true }
        if !reduceMotion { for p in Prop.allCases { step(p) } }
        let clear = reduceMotion ? Prop.allCases.allSatisfy { st($0).fade.x < 0.02 }
            : Prop.allCases.allSatisfy { p in let s = st(p); return (s.u.x < 0.02 && s.u.t == 0) || (s.u.t == 0 && !s.front && hidden(p)) }
        if clear != gate.clear { let g = gate; DispatchQueue.main.async { g.clear = clear } }
    }

    private func step(_ p: Prop) {
        var s = st(p)
        if !s.landed, s.u.t == 1, s.u.x > 0.97, s.u.v > 0 {
            s.landed = true; s.sq.v += 2.4; kickSq(0.25)
            if !answered { put(p, s); onLand(p); s = st(p) }
        }
        // the layer: in front once clear on the way out, behind once clear on the way home; never while touching
        let wantFront = s.u.t == 1 && s.u.x >= Self.clearU[p]!
        if wantFront != s.front, !overlaps(p) { s.front = wantFront }
        if p == .laptop, wantOpen, !opening, !answered, s.front, s.u.x > 0.85 { opening = true; put(p, s); lapOpen(); s = st(p) }
        if s.wantsHome {
            let arriving = !s.landed && s.u.t == 1 && (s.since.map { t - $0 < Self.arrive } ?? false)
            let lidOK = p != .laptop || lidOpen.x < 0.03
            let clear = p == .lens || !s.front || !overlaps(p)
            if !arriving, lidOK, clear {
                if p != .lens { s.front = false }
                s.wantsHome = false; s.landed = false; s.homing = true; s.since = nil
                s.u.to(0, p == .lens ? .leave : .stow)
                if p != .cup { kickSq(0.2) }
            }
        }
        if s.homing, s.u.x < 0.06, s.u.v <= 0 { s.homing = false; kickSq(0.3) }
        put(p, s)
    }

    /// The rig's pose with the wait's body on it, mirrored to the bot's side. Before the think pose the rig's own (the
    /// nod plays there); after the answer the gaze and size go back to the rig, which takes them up from where they are.
    func apply(to pose: inout BotPose, rig: BotRig) {
        if !poseTaken {
            guard t >= TH.pose || reduceMotion || idle != nil else { return }
            poseTaken = true; gx.snap(side * pose.gazeX); gy.snap(pose.gazeY); grow.snap(pose.grow)
            if idle != nil { gx.to(gx.t, .look); gy.to(gy.t, .look); grow.to(1, .soft) }   // only what the cues ask
            // the cue set the targets an instant ago; take them again from the rig's place
            else if reduceMotion { gx.to(-0.4, .slow); gy.to(-0.6, .slow); grow.to(0.97, .slow) }
            else { gx.to(-0.75, .look); gy.to(-0.9, .look); grow.to(0.93, .slow) }
        }
        if !answered {
            pose.gazeX = side * gx.x; pose.gazeY = gy.x; pose.grow = grow.x
        } else if !handedBack {
            handedBack = true; rig.adopt(gazeX: side * gx.x, gazeY: gy.x, grow: grow.x)
        }
        let s = sq.x + nz(t * 0.3) * 0.012
        pose.sx *= 1 + s * 0.75; pose.sy *= 1 - s
        pose.rot = side * rot.x; pose.px = side * px.x; pose.py = min(py.x, 1.6)
        pose.open *= max(0, lid.x)
        pose.glow = max(0, min(1, glow.x))
        pose.glowAt = faceLightCentre().map { CGPoint(x: side > 0 ? $0.x : 100 - $0.x, y: $0.y) }
    }

    // MARK: Geometry

    struct Placed: Sendable { let x: Double; let y: Double; let r: Double; let uc: Double }
    /// Where a prop is: on its path (u 0 stowed, 1 landed; past 1 it slides on a little along the path's end).
    func placed(_ p: Prop) -> Placed {
        let P = paths[p]!, u = st(p).u.x
        var x: Double, y: Double
        if u <= 0 { x = P[0].x; y = P[0].y }
        else if u >= 1 {
            let dx = P[3].x - P[2].x, dy = P[3].y - P[2].y, n = max(0.001, hypot(dx, dy))
            x = P[3].x + dx / n * (u - 1) * 18; y = p == .lens ? P[3].y : P[3].y + dy / n * (u - 1) * 18
        } else {
            let s = 1 - u
            x = s * s * s * P[0].x + 3 * s * s * u * P[1].x + 3 * s * u * u * P[2].x + u * u * u * P[3].x
            y = s * s * s * P[0].y + 3 * s * s * u * P[1].y + 3 * s * u * u * P[2].y + u * u * u * P[3].y
        }
        if p == .lens { x += lensX.x }
        let uc = min(1, max(0, u))
        return Placed(x: x, y: y, r: p == .lens ? -8 * sin(.pi * uc) + lensRot.x : 0, uc: uc)
    }

    /// The laptop's corners about its hinge (the sketch's lapGeom): the lid's back faces us, its screen the bot.
    struct LapGeom: Sendable {
        let hw: CGPoint, dv: CGPoint, lv: CGPoint, ph: Double
        let A0: CGPoint, B0: CGPoint, A1: CGPoint, B1: CGPoint, A2: CGPoint, B2: CGPoint, At: CGPoint, Bt: CGPoint, A3: CGPoint
        func deck(_ u: Double, _ v: Double) -> CGPoint {
            CGPoint(x: A1.x + (B1.x - A1.x) * v + dv.x * u, y: A1.y + (B1.y - A1.y) * v + dv.y * u)
        }
    }
    nonisolated static func lapGeom(turn: Double, open: Double, wob: Double) -> LapGeom {
        let n = hypot(1, turn), D = Lap.depth
        let hw = CGPoint(x: Lap.w2 / n, y: -Lap.fore * turn * Lap.w2 / n), dv = CGPoint(x: -turn * D / n, y: -Lap.fore * D / n)
        let ph = (open * Lap.open + wob) * .pi / 180
        let lv = CGPoint(x: dv.x * cos(ph), y: dv.y * cos(ph) - D * Lap.vert * sin(ph))
        func a(_ p: CGPoint, _ q: CGPoint) -> CGPoint { CGPoint(x: p.x + q.x, y: p.y + q.y) }
        let A1 = CGPoint(x: -hw.x, y: -hw.y), B1 = hw, th = CGPoint(x: 0, y: Lap.th)
        let A2 = a(A1, dv)
        return LapGeom(hw: hw, dv: dv, lv: lv, ph: ph, A0: a(A1, th), B0: a(B1, th), A1: A1, B1: B1, A2: A2, B2: a(B1, dv),
                       At: a(A1, lv), Bt: a(B1, lv), A3: a(A2, th))
    }
    var lapWob: Double { max(-1, min(1, key.x / 6)) * 0.8 }

    /// The outline points of a prop (unmirrored), for the overlap test.
    private func outline(_ p: Prop) -> [CGPoint] {
        let pp = placed(p)
        var out: [CGPoint] = []
        func edge(_ a: CGPoint, _ b: CGPoint, _ n: Int = 5) { for i in 0...n { let t = Double(i) / Double(n); out.append(CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)) } }
        switch p {
        case .laptop:
            let g = Self.lapGeom(turn: place.lap.turn, open: min(1.1, max(0, lidOpen.x)), wob: 0)
            func A(_ q: CGPoint) -> CGPoint { CGPoint(x: pp.x + q.x, y: pp.y + q.y) }
            for (a, b) in [(g.A0, g.B0), (g.B0, g.B1), (g.B1, g.Bt), (g.Bt, g.At), (g.At, g.A1), (g.A1, g.A0), (g.A1, g.A2), (g.A2, g.B2), (g.B2, g.B1)] { edge(A(a), A(b)) }
        case .cup:
            let K = Self.cupK, hx = place.cup.flip ? 17.0 : -17
            edge(CGPoint(x: pp.x - 10 * K, y: pp.y), CGPoint(x: pp.x + 10 * K, y: pp.y))
            edge(CGPoint(x: pp.x - 10.5 * K, y: pp.y - 20.4 * K), CGPoint(x: pp.x + 10.5 * K, y: pp.y - 20.4 * K))
            edge(CGPoint(x: pp.x - 10 * K, y: pp.y), CGPoint(x: pp.x - 10.5 * K, y: pp.y - 20.4 * K), 3)
            edge(CGPoint(x: pp.x + 10 * K, y: pp.y), CGPoint(x: pp.x + 10.5 * K, y: pp.y - 20.4 * K), 3)
            out.append(CGPoint(x: pp.x + hx * K, y: pp.y - 10 * K))
        case .lens:
            let R = Self.lensR + Self.lensRing, L = Self.lensL, c = cos(pp.r * .pi / 180), s = sin(pp.r * .pi / 180)
            var loc: [CGPoint] = (0..<16).map { i in let a = Double(i) / 16 * 2 * .pi; return CGPoint(x: cos(a) * R, y: -L + sin(a) * R) }
            loc += (0...6).map { CGPoint(x: 0, y: -Double($0) / 6 * (L - R)) } + [CGPoint(x: -13, y: 0), CGPoint(x: 13, y: 0)]
            out = loc.map { CGPoint(x: pp.x + $0.x * c - $0.y * s, y: pp.y + $0.x * s + $0.y * c) }
        }
        return out
    }
    /// A point (unmirrored) in the ball's own units, undoing the body's shift, tilt and squash about the foot.
    private func toBall(_ q: CGPoint) -> CGPoint {
        let s = sq.x, g = grow.x, sx = g * (1 + s * 0.75), sy = g * (1 - s)
        let dx = q.x - (Self.foot.x + px.x), dy = q.y - (Self.foot.y + min(py.x, 1.6)), a = -rot.x * .pi / 180
        let rx = dx * cos(a) - dy * sin(a), ry = dx * sin(a) + dy * cos(a)
        return CGPoint(x: Self.foot.x + rx / sx, y: Self.foot.y + ry / sy)
    }
    private func overlaps(_ p: Prop) -> Bool { outline(p).contains { let b = toBall($0); return Self.inBall(b.x, b.y) } }
    private func hidden(_ p: Prop) -> Bool { outline(p).allSatisfy { let b = toBall($0); return Self.inBall(b.x, b.y) } }
    /// The ball in its own units: centre line y 61.56, half width 44, 47.56 above and 34.44 below.
    static func inBall(_ x: Double, _ y: Double) -> Bool {
        let cy = 14 + 82 * 0.58, dx = (x - 50) / 44, dy = (y - cy) / (y < cy ? 82 * 0.58 : 82 * 0.42)
        return dx * dx + dy * dy < 1
    }

    /// The face light's centre in the ball's units (unmirrored): just above the open lid's top edge.
    private func faceLightCentre() -> CGPoint? {
        guard visible(.laptop), glow.x > 0.01 else { return nil }
        let pp = placed(.laptop), g = Self.lapGeom(turn: place.lap.turn, open: min(1.1, max(0, lidOpen.x)), wob: lapWob)
        let tc = CGPoint(x: pp.x + (g.At.x + g.Bt.x) / 2, y: pp.y + (g.At.y + g.Bt.y) / 2), b = toBall(tc)
        return CGPoint(x: b.x, y: b.y - 4)
    }

    /// What one frame draws, taken on the main actor before the canvas renders.
    struct Frame: Sendable {
        var side = 1.0, rm = false, turn = 0.3, flip = true
        var lap: Placed?, lens: Placed?, cup: Placed?, lapFront = false, lensFront = false, cupFront = false
        var lapFade = 1.0, lensFade = 1.0, cupFade = 1.0
        var lid = 0.0, light = 0.0, key = 0.0, wob = 0.0, lapSq = 0.0, lensSq = 0.0, cupSq = 0.0, glint = 0.0
        var steam = 0.0, wind = 0.0, lensFloor = 0.0
        var cloud: [Puff] = [], cloudOpacity = 0.0, cloudCentre = CGPoint.zero
        /// The wait's own clock (s), for the steam and the recordings' `-thinkingClock` label.
        var clock = 0.0, answeredAt: Double?
        /// Noise samples for the steam's two strands (11 points each).
        var steamNoise: [[Double]] = []
    }
    func frame() -> Frame {
        var f = Frame()
        f.side = side; f.rm = reduceMotion; f.turn = place.lap.turn; f.flip = place.cup.flip
        if visible(.laptop) { f.lap = placed(.laptop) }
        if visible(.lens) { f.lens = placed(.lens) }
        if visible(.cup) { f.cup = placed(.cup) }
        f.lapFront = lap.front; f.lensFront = lens.front; f.cupFront = cup.front
        if reduceMotion { f.lapFade = max(0, min(1, lap.fade.x)); f.lensFade = max(0, min(1, lens.fade.x)); f.cupFade = max(0, min(1, cup.fade.x)) }
        f.lid = lidOpen.x; f.light = light.x; f.key = key.x; f.wob = lapWob; f.lapSq = lap.sq.x; f.lensSq = lens.sq.x; f.cupSq = cup.sq.x
        f.glint = nz(t * 0.5 + 30); f.clock = t; f.answeredAt = answeredAt
        f.steam = steam.x; f.wind = wind.x; f.lensFloor = paths[.lens]![3].y
        if f.cup != nil { f.steamNoise = (0..<2).map { i in (0...10).map { k in nz(t * 0.8 + Double(k) / 10 * 1.5 + Double(i) * 9) } } }
        if let c = cloud() { f.cloud = c.puffs; f.cloudOpacity = c.opacity; f.cloudCentre = c.centre }
        return f
    }
    func visible(_ p: Prop) -> Bool { let s = st(p); return reduceMotion ? s.fade.x > 0.01 : (s.u.x > 0.012 || s.u.t > 0) }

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

/// The skeleton's spring (round 6/7 SP): k = (2π/d)², c = 4π(1−bounce)/d, stepped at 1/240 s.
struct PropSpring {
    enum Name {
        case eye, look, move, glide, soft, slow, heavy, leave, wob, snap, hop, carry, lag, roll, bub, rise, toss, arrive, stow
        case slide, arc, shut, fade, quick
        var db: (Double, Double) {
            switch self {
            case .eye: (0.15, 0); case .look: (0.34, 0); case .move: (0.42, 0.1); case .glide: (0.5, 0.06); case .soft: (0.6, 0)
            case .slow: (1.0, 0); case .heavy: (0.55, 0.2); case .leave: (0.42, 0); case .wob: (0.5, 0.34); case .snap: (0.2, 0.05)
            case .hop: (0.34, 0); case .carry: (0.2, 0.12); case .lag: (0.32, 0.3); case .roll: (0.95, 0.1); case .bub: (1.4, 0.1); case .rise: (0.5, 0.1)
            case .toss: (0.7, 0.2); case .arrive: (0.5, 0.15)
            case .stow: (0.2, 0)   // round 7: home behind the ball, measured fully hidden in ~0.3 s for B
            case .slide: (0.55, 0.14); case .arc: (0.8, 0.12); case .shut: (0.12, 0); case .fade: (0.36, 0); case .quick: (0.22, 0)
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

/// The props and the cloud, drawn in the bot's own units (viewBox 100) in the same context as the ball, mirrored about
/// x = 50 when the inward side is the left. Colours are the world's (no new palette): the laptop in the room's plum
/// surfaces, its screen's light and the cup, magnifier and cloud in the cream clay.
enum ThinkingDrawing {
    static func props(_ w: ThinkingWait.Frame, front: Bool, in ctx: inout GraphicsContext, world: World) {
        var l = ctx
        if w.side < 0 { l.translateBy(x: 100, y: 0); l.scaleBy(x: -1, y: 1) }
        if let p = w.lap, w.lapFront == front { var c = l; c.opacity = w.lapFade; laptop(w, p, in: &c, world: world) }
        if let p = w.lens, w.lensFront == front { var c = l; c.opacity = w.lensFade; lens(w, p, in: &c, world: world) }
        if let p = w.cup, w.cupFront == front { var c = l; c.opacity = w.cupFade; cup(w, p, in: &c, world: world) }
        if front, let p = w.cup { var c = l; c.opacity = w.cupFade; steam(w, p, in: &c, world: world) }   // above the ball, always
    }

    static func poly(_ pts: [CGPoint]) -> Path { var p = Path(); p.addLines(pts); p.closeSubpath(); return p }
    static func add(_ a: CGPoint, _ b: CGPoint) -> CGPoint { CGPoint(x: a.x + b.x, y: a.y + b.y) }
    static func lerp(_ a: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) }
    /// The sketch's soft floor shadow (#08040e at .62, .3 at 60 %, clear at the rim).
    static func floorShadow(_ ctx: inout GraphicsContext, _ c: CGPoint, rx: Double, ry: Double, opacity: Double) {
        guard opacity > 0.01, rx > 0, ry > 0 else { return }
        var l = ctx; l.opacity *= opacity
        l.translateBy(x: c.x, y: c.y); l.scaleBy(x: 1, y: ry / rx)
        let ink = Color(.sRGB, red: 0.03, green: 0.016, blue: 0.055)
        l.fill(Path(ellipseIn: CGRect(x: -rx, y: -rx, width: 2 * rx, height: 2 * rx)),
               with: .radialGradient(Gradient(stops: [.init(color: ink.opacity(0.62), location: 0), .init(color: ink.opacity(0.3), location: 0.6),
                                                      .init(color: ink.opacity(0), location: 1)]), center: .zero, startRadius: 0, endRadius: rx))
    }

    /// The laptop seen from behind (round 7): base, deck mostly hidden by the lid, the lid's back facing us with a soft
    /// mark, a lit rim and the screen's light spilling over its top edge. The screen itself faces the bot.
    static func laptop(_ w: ThinkingWait.Frame, _ pp: ThinkingWait.Placed, in ctx: inout GraphicsContext, world: World) {
        let P = world.palette, C = world.cream, op = min(1.1, max(0, w.lid))
        let g = ThinkingWait.lapGeom(turn: w.turn, open: op, wob: w.wob)
        var l = ctx
        l.translateBy(x: pp.x, y: pp.y); l.scaleBy(x: 1 + w.lapSq * 0.025, y: 1 - w.lapSq * 0.045)
        let mid0 = lerp(g.A0, g.B0, 0.5), mid = lerp(mid0, add(mid0, g.dv), 0.5)
        floorShadow(&l, mid, rx: ThinkingWait.Lap.w2 * 1.12, ry: abs(g.dv.y) * 0.62 + 2, opacity: 0.85)
        let keysP = [g.deck(0.12, 0.08), g.deck(0.12, 0.92), g.deck(0.55, 0.92), g.deck(0.55, 0.08)]
        l.fill(poly([g.A1, g.B1, g.B2, g.A2]), with: .linearGradient(Gradient(colors: [P.surface3.mix(P.fg4, 0.5).color, P.surface3.mix(P.fg4, 0.3).color]),
                                                                    startPoint: g.A2, endPoint: g.B1))
        l.fill(poly(keysP), with: .color(P.surface3.mix(P.ink, 0.3).color))
        l.fill(poly([g.deck(0.64, 0.32), g.deck(0.64, 0.68), g.deck(0.9, 0.68), g.deck(0.9, 0.32)]), with: .color(P.surface3.mix(P.fg4, 0.42).color))
        let li = w.light * min(1, max(0, (op - 0.35) * 3)), fk = 1 + min(1, max(0, w.key / 6)) * 0.35
        if li > 0.01 {
            var lit = l; lit.opacity *= li * 0.22; lit.blendMode = .screen; lit.addFilter(.blur(radius: 0.6))
            lit.fill(poly(keysP), with: .color(C.top.color))
        }
        if w.turn > 0.02 { l.fill(poly([g.A0, g.A1, g.A2, g.A3]), with: .color(P.surface3.mix(P.ink, 0.45).color)) }
        l.fill(poly([g.A0, g.B0, g.B1, g.A1]), with: .color(P.surface3.mix(P.ink, 0.25).color))
        var edge = Path(); edge.addLines([g.A0, g.A1, g.B1]); l.stroke(edge, with: .color(C.top.color.opacity(0.14)), lineWidth: 0.5)
        let tc = lerp(g.At, g.Bt, 0.5)
        if li > 0.01 {   // the screen's light spilling over the lid's top edge
            var sp = l; sp.opacity *= li * 0.42 * fk; sp.blendMode = .screen; sp.addFilter(.blur(radius: 3.2))
            let c = CGPoint(x: tc.x + g.dv.x * 0.3, y: tc.y - 4), rx = ThinkingWait.Lap.w2 * 0.95
            sp.translateBy(x: c.x, y: c.y); sp.scaleBy(x: 1, y: 9 / rx)
            sp.fill(Path(ellipseIn: CGRect(x: -rx, y: -rx, width: 2 * rx, height: 2 * rx)),
                    with: .radialGradient(Gradient(colors: [C.top.color.opacity(0.95), C.top.color.opacity(0)]), center: .zero, startRadius: 0, endRadius: rx))
        }
        if op > 0.08 { l.fill(poly([g.At, g.Bt, add(g.Bt, CGPoint(x: -0.8, y: -1.2)), add(g.At, CGPoint(x: -0.8, y: -1.2))]), with: .color(P.surface3.mix(P.ink, 0.35).color)) }
        let lidP = poly([g.A1, g.B1, g.Bt, g.At])
        let top = CGPoint(x: min(g.A1.x, g.At.x), y: min(g.At.y, g.Bt.y)), bottom = CGPoint(x: max(g.B1.x, g.Bt.x), y: max(g.A1.y, g.B1.y))
        l.fill(lidP, with: .linearGradient(Gradient(colors: [P.surface3.mix(P.fg4, 0.85).color, P.surface3.mix(P.ink, 0.8).color, P.surface3.mix(P.ink, 0.45).color]),
                                           startPoint: top, endPoint: CGPoint(x: top.x + (bottom.x - top.x) * 0.35, y: bottom.y)))
        l.fill(lidP, with: .linearGradient(Gradient(stops: [.init(color: .white.opacity(0), location: 0), .init(color: .white.opacity(0.07), location: 0.22),
                                                            .init(color: .white.opacity(0), location: 0.34)]),
                                           startPoint: CGPoint(x: top.x, y: 0), endPoint: CGPoint(x: bottom.x, y: 0)))
        let c = lerp(lerp(g.A1, g.B1, 0.5), tc, 0.52), ang = atan2(g.hw.y, g.hw.x)
        let ry = 4.2 * min(1, max(0, abs(g.lv.y) / (ThinkingWait.Lap.depth * ThinkingWait.Lap.vert)))
        if ry > 0.05 {
            var m = l; m.translateBy(x: c.x, y: c.y); m.rotate(by: .radians(ang))
            m.fill(Path(ellipseIn: CGRect(x: -4.2, y: -ry, width: 8.4, height: 2 * ry)), with: .color(C.top.color.opacity(0.075)))
        }
        var rim = Path(); rim.addLines([g.At, g.Bt])
        l.stroke(rim, with: .color(C.top.color.opacity(li > 0.02 ? 0.25 + li * 0.45 : 0.18)), style: StrokeStyle(lineWidth: 0.9, lineCap: .round))
        var hinge = Path(); hinge.addLines([g.A1, g.B1])
        l.stroke(hinge, with: .color(P.ink.mix(P.surface2, 0.6).color), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
    }

    /// The magnifier (round 7): a foot, a stem, a ring; it stands on its foot.
    static func lens(_ w: ThinkingWait.Frame, _ pp: ThinkingWait.Placed, in ctx: inout GraphicsContext, world: World) {
        let C = world.cream, R = ThinkingWait.lensR, L = ThinkingWait.lensL, ro = R + ThinkingWait.lensRing
        let near = min(1, max(0, 1 - (w.lensFloor - pp.y) / 30))
        floorShadow(&ctx, CGPoint(x: pp.x, y: w.lensFloor + 0.5), rx: 15, ry: 15 * 0.12 + 1.6, opacity: near * 0.8)
        var l = ctx
        l.translateBy(x: pp.x, y: pp.y); l.rotate(by: .degrees(pp.r))
        l.scaleBy(x: 1 + w.lensSq * 0.03, y: 1 - w.lensSq * 0.05)
        let sand = Gradient(colors: [C.top.color, C.mid.color, C.low.color]), side = Gradient(colors: [C.low.color, C.top.color, C.mid.color])
        var base = Path()
        base.move(to: CGPoint(x: -13, y: -2.2)); base.addLine(to: CGPoint(x: -13, y: -1.4))
        base.addCurve(to: CGPoint(x: 13, y: -1.4), control1: CGPoint(x: -13, y: 0.6), control2: CGPoint(x: 13, y: 0.6))
        base.addLine(to: CGPoint(x: 13, y: -2.2)); base.closeSubpath()
        l.fill(base, with: .linearGradient(side, startPoint: CGPoint(x: -13, y: 0), endPoint: CGPoint(x: 13, y: 0)))
        l.fill(Path(ellipseIn: CGRect(x: -13, y: -5.2, width: 26, height: 6)), with: .radialGradient(sand, center: CGPoint(x: -4, y: -4.5), startRadius: 0, endRadius: 20))
        let stemTop = L - ro - 4.6
        l.fill(poly([CGPoint(x: -3.2, y: -2.6), CGPoint(x: -2.4, y: -stemTop), CGPoint(x: 2.4, y: -stemTop), CGPoint(x: 3.2, y: -2.6)]),
               with: .linearGradient(side, startPoint: CGPoint(x: -3.2, y: 0), endPoint: CGPoint(x: 3.2, y: 0)))
        l.fill(Path(roundedRect: CGRect(x: -5.6, y: -(L - ro + 0.4), width: 11.2, height: 5.4), cornerRadius: 2),
               with: .radialGradient(sand, center: CGPoint(x: -2, y: -(L - ro)), startRadius: 0, endRadius: 8))
        let c = CGPoint(x: 0, y: -L)
        l.fill(Path(ellipseIn: CGRect(x: c.x - R, y: c.y - R, width: 2 * R, height: 2 * R)), with: .color(world.palette.fg.color.opacity(0.13)))
        var ring = Path()
        ring.addEllipse(in: CGRect(x: c.x - ro, y: c.y - ro, width: 2 * ro, height: 2 * ro))
        ring.addEllipse(in: CGRect(x: c.x - R, y: c.y - R, width: 2 * R, height: 2 * R))
        l.fill(ring, with: .radialGradient(sand, center: CGPoint(x: c.x - 8, y: c.y - 12), startRadius: 0, endRadius: 36), style: FillStyle(eoFill: true))
        let a0 = (-140 + w.glint * 6) * .pi / 180, gr = R - 3
        var glint = Path(); glint.addArc(center: c, radius: gr, startAngle: .radians(a0), endAngle: .radians(a0 + 42 * .pi / 180), clockwise: false)
        l.stroke(glint, with: .color(C.top.color.opacity(0.62)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
        var glint2 = Path(); glint2.addArc(center: c, radius: gr, startAngle: .radians(a0 + 58 * .pi / 180), endAngle: .radians(a0 + 70 * .pi / 180), clockwise: false)
        l.stroke(glint2, with: .color(C.top.color.opacity(0.3)), style: StrokeStyle(lineWidth: 1, lineCap: .round))
    }

    static let cupBody = SVGPath.path("M-10 -17 C-10 -9 -8.2 -4 -7 -2.4 A7 2.2 0 0 0 7 -2.4 C8.2 -4 10 -9 10 -17 A10 3.4 0 0 1 -10 -17Z")
    static let cupHandle = SVGPath.path("M-9.4 -14.6 C-16.4 -15.6 -17.4 -5.4 -8.2 -5.2 L-8.4 -7.8 C-13.6 -8.2 -13.4 -12.8 -9.8 -12.2Z")

    /// §95 / round 7: a clay mug about 40 % of the bot's width, full of coffee, its handle on the far side.
    static func cup(_ w: ThinkingWait.Frame, _ pp: ThinkingWait.Placed, in ctx: inout GraphicsContext, world: World) {
        let C = world.cream, K = ThinkingWait.cupK, s = w.cupSq * 0.06
        var l = ctx
        l.translateBy(x: pp.x, y: pp.y); l.scaleBy(x: K * (1 + s * 0.55), y: K * (1 - s))
        let ink = Color(.sRGB, red: 0.03, green: 0.016, blue: 0.055), edge = C.shade.color
        var sh = l; sh.opacity *= 0.42; sh.addFilter(.blur(radius: 0.6)); sh.fill(Path(ellipseIn: CGRect(x: -8.4, y: -2.2, width: 16.8, height: 3.6)), with: .color(ink))
        let cupv = GraphicsContext.Shading.linearGradient(Gradient(stops: [.init(color: C.mid.color, location: 0), .init(color: C.top.color, location: 0.3),
                                                                            .init(color: C.mid.color, location: 0.75), .init(color: C.low.color, location: 1)]),
                                                          startPoint: CGPoint(x: -10, y: 0), endPoint: CGPoint(x: 10, y: 0))
        var h = l; if w.flip { h.scaleBy(x: -1, y: 1) }
        h.fill(cupHandle, with: cupv); h.stroke(cupHandle, with: .color(edge.opacity(0.2)), lineWidth: 0.4)
        l.fill(cupBody, with: cupv)
        var hl = l; hl.addFilter(.blur(radius: 0.6))
        var hp = Path(); hp.move(to: CGPoint(x: -5.8, y: -14.2)); hp.addCurve(to: CGPoint(x: -4.4, y: -3.6), control1: CGPoint(x: -6, y: -9), control2: CGPoint(x: -5.2, y: -5.6))
        hl.stroke(hp, with: .color(C.top.color.opacity(0.5)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        l.stroke(cupBody, with: .color(edge.opacity(0.2)), lineWidth: 0.45)
        let rim = Path(ellipseIn: CGRect(x: -10, y: -20.4, width: 20, height: 6.8))
        l.fill(rim, with: .color(C.top.color)); l.stroke(rim, with: .color(edge.opacity(0.16)), lineWidth: 0.4)
        let inner = Path(ellipseIn: CGRect(x: -8.9, y: -19.75, width: 17.8, height: 5.7))
        l.fill(inner, with: .linearGradient(Gradient(stops: [.init(color: C.low.mix(C.shade, 0.75).color, location: 0), .init(color: C.low.mix(C.shade, 0.6).color, location: 0.6),
                                                             .init(color: C.low.color, location: 1)]), startPoint: CGPoint(x: 0, y: -19.75), endPoint: CGPoint(x: 0, y: -14.05)))
        var cf = l; cf.clip(to: inner)
        cf.fill(Path(ellipseIn: CGRect(x: -8.6, y: -19.3, width: 17.2, height: 5.4)),
                with: .radialGradient(Gradient(colors: [C.shade.mix(C.low, 0.7).color, C.shade.mix(P0, 0.75).color]), center: CGPoint(x: -1.7, y: -18.5), startRadius: 0, endRadius: 9))
        var gl = cf; gl.addFilter(.blur(radius: 0.6))
        gl.fill(Path(ellipseIn: CGRect(x: -6.2, y: -18.2, width: 6.4, height: 1.6)), with: .color(C.top.color.opacity(0.28)))
    }
    /// The coffee's darkest tone: the cream's shade taken toward black.
    static let P0 = RGBA(unit: 0.1, 0.06, 0.06, 1)

    /// The steam: two strands rising from the rim, readable at the app's size, bent by the bot's breath.
    static func steam(_ w: ThinkingWait.Frame, _ pp: ThinkingWait.Placed, in ctx: inout GraphicsContext, world: World) {
        let k = w.steam * min(1, max(0, pp.uc * 2 - 1))
        guard k > 0.01, w.steamNoise.count == 2 else { return }
        let rimY = pp.y - 17 * ThinkingWait.cupK, flip = w.flip
        var l = ctx; l.opacity *= min(1, k * 1.1); l.addFilter(.blur(radius: 0.7))
        let stm = Gradient(stops: [.init(color: world.cream.top.color.opacity(0), location: 0), .init(color: world.cream.top.color.opacity(0.62), location: 0.2),
                                   .init(color: world.cream.top.color.opacity(0), location: 1)])
        for i in 0..<2 {
            var p = Path()
            for j in 0...10 {
                let h = Double(j) / 10, y = rimY - 3 - h * 30 * (1 - w.wind * 0.25)
                let x = pp.x + (i == 1 ? 4.4 : -3.6) + w.steamNoise[i][j] * 4 * h + w.wind * (flip ? 14 : -14) * h * h
                if j == 0 { p.move(to: CGPoint(x: x, y: y)) } else { p.addLine(to: CGPoint(x: x, y: y)) }
            }
            l.stroke(p, with: .linearGradient(stm, startPoint: CGPoint(x: 0, y: rimY - 3), endPoint: CGPoint(x: 0, y: rimY - 33)),
                     style: StrokeStyle(lineWidth: i == 0 ? 4 : 3.2, lineCap: .round))
        }
    }

    #if DEBUG
    static let showsClock = ProcessInfo.processInfo.arguments.contains("-thinkingClock")
    /// The recordings' label: the wait's own time, and when the answer came.
    static func clock(_ f: ThinkingWait.Frame, in ctx: inout GraphicsContext) {
        guard showsClock else { return }
        let s = String(format: "%.2f s", f.clock) + (f.answeredAt.map { String(format: " · cevap %.2f", $0) } ?? "")
        ctx.draw(Text(verbatim: s).font(.system(size: 18, weight: .semibold).monospacedDigit()).foregroundColor(.white.opacity(0.85)),
                 at: CGPoint(x: 50, y: -46), anchor: .center)
    }
    #endif

    static func cloud(_ cl: ThinkingWait.Frame, in ctx: inout GraphicsContext, world: World) {
        guard !cl.cloud.isEmpty else { return }
        var l = ctx; l.opacity = cl.cloudOpacity
        if cl.side < 0 { l.translateBy(x: 100, y: 0); l.scaleBy(x: -1, y: 1) }
        let C = world.cream, g = Gradient(stops: [.init(color: C.top.color, location: 0), .init(color: C.mid.color, location: 0.6), .init(color: C.low.color, location: 1)])
        let shading = GraphicsContext.Shading.radialGradient(g, center: CGPoint(x: cl.cloudCentre.x - 8, y: cl.cloudCentre.y - 9), startRadius: 0, endRadius: 32)
        for p in cl.cloud { l.fill(Path(ellipseIn: CGRect(x: p.x - p.r, y: p.y - p.r, width: 2 * p.r, height: 2 * p.r)), with: shading) }
    }

    /// The screen's light on the bot's face (laptop open), inside the ball, centred just above the lid's top edge
    /// (round 7: rx 40, ry 34, glow × 0.85).
    static func faceLight(_ glow: Double, at c: CGPoint?, in ctx: inout GraphicsContext, world: World) {
        guard glow > 0.01 else { return }
        let c = c ?? CGPoint(x: 50, y: 102)
        var l = ctx
        l.clip(to: SVGPath.path(Tokens.Bot.elements.first { $0["class"] == "o-rig-shape" }?["d"] ?? ""))
        l.opacity = min(1, glow) * 0.85; l.blendMode = .screen
        l.translateBy(x: c.x, y: c.y); l.scaleBy(x: 1, y: 34.0 / 40)
        l.fill(Path(ellipseIn: CGRect(x: -40, y: -40, width: 80, height: 80)),
               with: .radialGradient(Gradient(colors: [world.cream.top.color.opacity(0.95), world.cream.top.color.opacity(0)]), center: .zero, startRadius: 0, endRadius: 40))
    }
}
