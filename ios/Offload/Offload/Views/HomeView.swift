import SwiftUI
import OffloadCore
import OffloadKit

/// Feeling: "everything is held". The date, one sentence about the day, the day's things, the bot's
/// one line, and two ways to put something down (speak, type).
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showSettings = false
    /// The one bot flies between its rest and the stage on `travel` (recorded stage.open / stage.close).
    @State private var travelling = false
    @State private var atStage = false
    @State private var stageBot: CGPoint?
    /// Low Power Mode holds the light still (as Reduce Motion does); the adaptive quality steps are not ported yet.
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

    /// While placing, the stage shows what it heard (ring rows) for `heardHold`, then closes so the things land home.
    @State private var showingHeard = false
    /// D64 #15: while the talk goes on (the stage is open), the home stays as it was when the stage opened; what the
    /// turns changed shows only when the talk ends, through the tour (also after a turn that ended in a question or
    /// a proposal, answered or dismissed). `frozenAt` is the last change set already shown then.
    @State private var frozen: OffloadState?
    @State private var frozenAt: String?
    /// The tour after placing (Home/Tour.swift) and the pop controller whose source frames it reads.
    @State private var tour = TourState()
    @State private var pop = PopController()
    @State private var homeSize: CGSize = .zero
    @State private var stageBow: CGSize = .zero
    @State private var lineOn = true
    @State private var lineAt = Date()
    @State private var homeOrigin: CGPoint = .zero
    /// The nod fires with the outcome (the prototype has no delay); the pop bot is still, so the resting one nods
    /// as the pop leaves.
    static let nodDelay: Double = 0
    /// The heard rows hold before the stage closes (Tokens.Stage.Hold).
    static func heardHold(rows: Int) -> Double { Tokens.Stage.Hold.heardHold + Tokens.Stage.Hold.heardHoldPerRow * Double(rows) }

    private var stageOpen: Bool {
        switch model.session.phase {
        case .idle: return false
        case .placing: return showingHeard
        default: return true
        }
    }

    var body: some View {
        // Re-read the clock each minute: the day turns over while the app stays open (midnight rollover).
        TimelineView(.everyMinute) { _ in content }
    }

    @ViewBuilder private var content: some View {
        let now = model.now
        let state = frozen ?? model.session.state
        ZStack {
            LightView(still: reduceMotion || lowPower, quality: QualityGovernor.shared.level).ignoresSafeArea()
                .onAppear { QualityGovernor.shared.start() }
                .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
                    lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
                }

            // The ported home (Home/HomeScreen): fills the device; header at 35 % of the usable height.
            GeometryReader { geo in
                // Outcomes go through the kit's Session (the core applies them; Geri al undoes). No dock on the home
                // (the goldens): the bot at rest is the way in; the stage carries the keyboard and mic controls.
                HomeWithPop(data: HomeData(state, now: now), state: state, height: geo.size.height,
                            choose: { id, action in
                                // A move: the thing waits unseen in its new place, the pop closes into its old place,
                                // and the bot carries it over (runTour `carry`).
                                let moves = Self.moves(action) && !reduceMotion, src = pop.from, srcScroll = pop.fromScroll
                                // The carried thing looks as it did where it was touched (its row before the change).
                                let before = HomeData(model.session.state, now: model.now)
                                let shown = (before.today + before.picks + (before.pinned.map { [$0.share] } ?? [])).first { $0.id == pop.sourceKey }
                                if moves { pop.keepSource = true; tour.pending.insert(id.rawValue) }
                                #if DEBUG
                                MotionProbe.appRun()   // `-probeRun motion.<id>`: probes the outcome in the app itself
                                #endif
                                // The outcome re-lays the list (rows move, appear, leave). A thing that leaves for
                                // another day re-lays it on `stack`, as the prototype's render FLIP moves every element
                                // (core.js:2093–2101): the rows below and the scroll clamp of the shorter column
                                // (HomeScreen ColumnFloor) then run on one spring, so nothing on screen jumps. A form
                                // change in place (done, dropped) stays on `settle`.
                                withAnimation(Anim.spring(Self.moves(action) ? Tokens.Motion.stack : Tokens.Motion.settle)) { model.send(.choose(id, action)) }
                                // Prototype botFeel: a closed thing, share or work → the settled breath; a dropped one → a nod.
                                if let g = Self.gesture(action) { BotCue.play(g, after: Self.nodDelay) }
                                // Moved to another day: the bot takes it there (the tour, one stop), once the pop is gone.
                                if Self.moves(action) {
                                    Task {
                                        let thing = model.session.state.things.first { $0.id == id }
                                        let carry = moves && src != .zero ? thing.map { Carried(id: id.rawValue, row: shown ?? HomeData.row($0, now: model.now), from: src, scroll: srcScroll) } : nil
                                        if let carry {
                                            // The thing stays where the pop set it down (it is there when the plate lands).
                                            await Self.until { pop.p.target == 0 && pop.p.value < Self.landedAt }
                                            tour.carried = carry; tour.held = 0
                                        }
                                        // The pop's bot is home when the pop has left (the travel spring settles).
                                        await Self.until { !pop.isOpen }
                                        tour.active = true
                                        await runTour(added: [], changed: [id.rawValue], fromStage: false, carry: carry)
                                    }
                                }
                            },
                            controller: pop,
                            onBot: { model.beginListening(voice: true) },
                            onBotLong: { showSettings = true },
                            restingBot: !stageOpen && !travelling && tour.bot == nil)
                    .environment(\.tour, tour)
                    // Any touch during the tour finishes it at once (prototype: tap or scroll ends the tour).
                    .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in if tour.active { tour.cut += 1 } }, including: tour.active ? .all : .subviews)
                    // A touch or scroll on the home hushes the bot's line (prototype pointerdown / scroll → hushFloat).
                    .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in
                        if lineOn, !tour.active, Date().timeIntervalSince(lineAt) > BotLineView.hushAfter { lineOn = false }
                    })
            }
            .ignoresSafeArea(.keyboard)
            .overlay(alignment: .bottomTrailing) {
                // The bot's one line floats above the resting bot (core.css:389 `.o-say.is-float`): right at the
                // gutter, bottom at the bot's own bottom inset + the bot + `lineAboveBot`, so it sits over the bot
                // on any device (the bot rests at the frame's bottom inset from the safe area, HomeScreen).
                let d = BotView.diameter
                BotLineView(on: lineOn && !stageOpen && !pop.isOpen)
                    .animation(Anim.spring(Tokens.Motion.quick), value: lineOn && !stageOpen && !pop.isOpen)
                    .padding(.leading, Tokens.Space.gutter)
                    .padding(.trailing, Tokens.Space.gutter)
                    .padding(.bottom, BotView.bottomGap + d + BotLineView.lineAboveBot)
            }
            .blur(radius: stageOpen ? Tokens.Blur.scrim : 0)
            .allowsHitTesting(!stageOpen)

            if stageOpen {
                StageView(drawsBot: !travelling, onBotCenter: { stageBot = $0 })
                    .transition(.opacity)
            }
            // Above the blur and the stage: the one bot in flight.
            GeometryReader { geo in travellingBot(geo) }.allowsHitTesting(false).ignoresSafeArea(.keyboard)
        }
        .animation(reduceMotion ? .easeInOut(duration: Tokens.Motion.reducedMotionFade) : Anim.spring(Tokens.Motion.scene), value: stageOpen)
        .onChange(of: isPlacing) {
            guard isPlacing, case .placing(let p) = model.session.phase else { return }
            showingHeard = true
            Feedback.shared.play(.land)
            let placed = model.placed(p), added = placed.added.map(\.rawValue), changed = placed.changed.map(\.rawValue)
            // The new things wait clear until the bot brings them (they are in the state already).
            tour.pending = Set(added); tour.glowAt = [:]; tour.active = !(added + changed).isEmpty
            Task {
                try? await Task.sleep(for: .seconds(Self.heardHold(rows: added.count + changed.count)))
                if tour.active { await runTour(added: added, changed: changed) } else { showingHeard = false }
                BotCue.play(.settled, after: Self.nodDelay)   // placing held (prototype endTour → settle "held")
            }
        }
        .onChange(of: stageOpen) { releaseOrFreeze() }
        .onChange(of: stageOpen) {
            // Leaving for a tour, the bot goes from the stage to the first thing, not home (runTour carries it).
            guard !reduceMotion, !(tour.active && !stageOpen) else { atStage = stageOpen; return }
            travelling = true
            BotCue.play(.antic)
            let a = stageOpen ? restPoint : stagePoint, b = stageOpen ? stagePoint : restPoint, bow = botBow(from: a, to: b)
            withAnimation(Anim.spring(Tokens.Motion.land)) { stageBow = bow }
            Task { try? await Task.sleep(for: .seconds(Self.springSettle(Tokens.Motion.travel) / 1.4 * 0.3))
                withAnimation(Anim.spring(Tokens.Motion.travel)) { stageBow = .zero } }
            withAnimation(Anim.spring(Tokens.Motion.travel), completionCriteria: .logicallyComplete) {
                atStage = stageOpen
            } completion: { travelling = false; BotCue.play(.settle) }   // arrival (prototype botTravel → settle)
        }
        .onChange(of: model.session.line) { lineOn = true; lineAt = Date() }
        // The stage's result comes home as the line (prototype endTour → floatSay), even when its words repeat.
        .onChange(of: stageOpen) { if stageOpen { lineOn = false } else { lineOn = true; lineAt = Date() } }
        .onChange(of: pop.isOpen) { if pop.isOpen { lineOn = false } }
        .sheet(isPresented: $showSettings) { SettingsView() }
    }

    /// The bot's gesture for an outcome (prototype botFeel): none for the others (Bugün değil, Geri al).
    static func gesture(_ a: Action) -> BotCue.Gesture? {
        switch a {
        case .close, .closePart, .closeWork: return .settled
        case .drop: return .nod
        default: return nil
        }
    }

    /// Freezes the home as the stage opens; as it closes without a placing (a question or a proposal answered with
    /// no change, or dismissed), shows what the talk changed and tours it. Before the stage→rest flight handler, so
    /// a tour it starts takes the bot.
    private func releaseOrFreeze() {
        if stageOpen {
            if frozen == nil { frozen = model.session.state; frozenAt = model.session.lastChanges?.utterance }
            return
        }
        guard frozen != nil, !tour.active else { return }
        let ch = model.session.lastChanges
        frozen = nil
        guard let ch, ch.utterance != frozenAt, !ch.rows.isEmpty, !reduceMotion else { return }
        let added = ch.rows.filter { if case .added = $0.change { return true } else { return false } }.map(\.id.rawValue)
        let changed = ch.rows.map(\.id.rawValue).filter { !added.contains($0) }
        tour.pending = Set(added); tour.glowAt = [:]; tour.active = true
        Task { await runTour(added: added, changed: changed) }
    }

    /// The tour (prototype `place`): home order, up to five visits, the rest in one sweep, then the bot goes home.
    private func runTour(added: [String], changed: [String], fromStage: Bool = true, carry: Carried? = nil) async {
        let cutAt = tour.cut
        var alive: Bool { tour.cut == cutAt }
        let d = BotView.diameter
        // Out from the stage: the tour bot starts where the stage's bot is, at the stage's scale (else from its rest).
        tour.bot = fromStage ? stagePoint : rest
        tour.botScale = fromStage ? StageLayout.botScale : 1
        frozen = nil   // the talk is over: the home takes what it changed as the stage leaves (new things wait clear)
        showingHeard = false
        if let c = carry, alive {
            // Pick up (D53 #8): the bot goes to the thing where its pop closed, the thing rises into the bot's hold
            // on `carry`, and rides there to its new place (the visit below lands it from the bot).
            tour.carried = c
            let s: CGFloat = 0.62, z = d * s
            let r = c.rect(at: pop.scroll)
            fly(to: CGPoint(x: min(homeSize.width - z / 2 - 4, r.maxX - z * 0.3), y: r.minY + min(r.height / 2, 24)), scale: s)
            try? await Task.sleep(for: .seconds(Self.springSettle(Tokens.Motion.travel) * 0.8))
            if alive {
                withAnimation(Anim.spring(Tokens.Motion.carry)) { tour.held = 1 }
                Feedback.shared.play(.selection)
                try? await Task.sleep(for: .seconds(Self.springSettle(Tokens.Motion.carry)))
            }
        }
        let order = homeOrder()
        let ids = (added + changed).sorted { (order.firstIndex(of: $0) ?? .max) < (order.firstIndex(of: $1) ?? .max) }
        for (i, id) in ids.enumerated() where alive {
            if i == Self.visits { break }
            let last = i == ids.count - 1 || i == Self.visits - 1
            // Reveal: open its stack, wait for the stack spring, then scroll only if it is outside the band.
            tour.focus = id
            try? await Task.sleep(for: .seconds(0.12))
            // A deadline with no row: the strip may slide to its card first (stack); read the frame after it.
            if !pop.sources.contains(where: { HomeScreen.thingID($0.key) == id && !$0.key.hasPrefix("dl:") }), pop.sources["dl:" + id] != nil {
                try? await Task.sleep(for: .seconds(Self.springSettle(Tokens.Motion.stack)))
            }
            if let r = frame(of: id), r.minY < 0.2 * homeSize.height || r.maxY > homeSize.height - 170 {
                // A deadline with no row is reached by its strip card.
                tour.scroll = pop.sources.contains { HomeScreen.thingID($0.key) == id && !$0.key.hasPrefix("dl:") } ? id : "dl:" + id
                tour.scrollTick += 1
                try? await Task.sleep(for: .seconds(Self.springSettle(Tokens.Motion.travel)))
            } else if tour.focus != nil {
                try? await Task.sleep(for: .seconds(Self.springSettle(Tokens.Motion.stack) * 0.6))
            }
            guard alive, let r = frame(of: id) else { continue }
            // Beside the thing (prototype besideRect, scale .62).
            let s: CGFloat = 0.62, z = d * s
            let target = CGPoint(x: min(homeSize.width - z / 2 - 4, r.maxX - z * 0.3), y: r.minY + min(r.height / 2, 24))
            fly(to: target, scale: s)
            try? await Task.sleep(for: .seconds(Self.springSettle(Tokens.Motion.travel) * 0.8))
            guard alive else { break }
            if tour.pending.contains(id) {
                // Jump (unanimated) to the bot, then land from there on its own transaction.
                tour.from[id] = CGSize(width: target.x - r.midX, height: target.y - r.midY)
                try? await Task.sleep(for: .seconds(1.0 / 60))
                // The carried copy leaves the bot as the thing itself lands (one thing, handed over on `land`).
                withAnimation(Anim.spring(Tokens.Motion.land)) { _ = tour.pending.remove(id); if tour.carried?.id == id { tour.carried = nil } }
            }
            tour.glowAt[id] = Date()
            Feedback.shared.play(.land)
            BotCue.play(.nod)
            try? await Task.sleep(for: .seconds(last ? 0.24 : 0.17))
        }
        // The rest (and everything left on a touch) arrive together.
        withAnimation(Anim.spring(Tokens.Motion.land)) {
            for id in tour.pending { tour.glowAt[id] = Date() }
            tour.pending = []
            tour.carried = nil
        }
        tour.focus = nil
        // Home: the bot travels back to its rest, then the resting bot takes over.
        let home = rest
        fly(to: nil, scale: 1, from: tour.bot ?? home, toPoint: home)
        withAnimation(Anim.spring(Tokens.Motion.travel), completionCriteria: .logicallyComplete) {
            tour.bot = home; tour.botScale = 1
        } completion: {
            tour.bot = nil; tour.active = false
        }
    }

    /// One bot flight (prototype botTo → motion.travel): the crouch as it pushes off, the move on `travel`, the path
    /// bowed out on `land` and straightened on `travel` from about 40 % of the way. With `to` nil only the bow and the
    /// crouch are started (the caller moves the bot).
    private func fly(to target: CGPoint?, scale: CGFloat, from: CGPoint? = nil, toPoint: CGPoint? = nil) {
        guard !reduceMotion else { if let target { tour.bot = target; tour.botScale = scale }; return }
        let a = from ?? tour.bot ?? rest, b = target ?? toPoint ?? rest
        BotCue.play(.antic)
        let bow = botBow(from: a, to: b)
        if bow != .zero {
            withAnimation(Anim.spring(Tokens.Motion.land)) { tour.bow = bow }
            Task { try? await Task.sleep(for: .seconds(Self.springSettle(Tokens.Motion.travel) / 1.4 * 0.3))
                withAnimation(Anim.spring(Tokens.Motion.travel)) { tour.bow = .zero } }
        }
        if let target { withAnimation(Anim.spring(Tokens.Motion.travel)) { tour.bot = target; tour.botScale = scale } }
    }

    /// Outcomes that send a thing elsewhere: the bot takes it there.
    static func moves(_ a: Action) -> Bool {
        switch a { case .move, .notToday, .edit: return true; default: return false }
    }

    /// Visits before the sweep (prototype visitN).
    static let visits = 5
    /// About when a spring has come to rest (its response × 1.4).
    static func springSettle(_ s: Spring) -> Double { 2 * .pi / sqrt(s.stiffness) * 1.4 }

    /// Thing ids in the order the home draws them (prototype place → walk).
    private func homeOrder() -> [String] {
        let data = HomeData(model.session.state, now: model.now)
        return (data.today.map(\.id) + data.groups.flatMap { $0.items.map(\.id) } + data.picks.map(\.id)
                + (data.waiting?.items.map(\.id) ?? []) + data.ahead.flatMap { $0.items.map(\.id) }).map(HomeScreen.thingID)
    }

    /// A thing's frame in home coordinates, from the pop's source frames (rows and pieces report theirs).
    /// A thing with no row or piece (a deadline in the strip) is found by its strip card.
    private func frame(of id: String) -> CGRect? {
        pop.sources.first { HomeScreen.thingID($0.key) == id && !$0.key.hasPrefix("dl:") }?.value
            ?? pop.sources["dl:" + id]
    }

    private var restPoint: CGPoint { rest }
    private var stagePoint: CGPoint {
        stageBot.map { CGPoint(x: $0.x - homeOrigin.x, y: $0.y - homeOrigin.y) }
            ?? CGPoint(x: Tokens.Space.gutter + BotView.diameter * StageLayout.botScale / 2, y: homeSize.height * StageLayout.lyricTop + StageLayout.lineMid)
    }

    private var rest: CGPoint {
        BotView.rest(in: homeSize)
    }

    /// The pop's progress below which its plate reads as landed (the carried copy takes its place).
    static let landedAt = 0.02

    /// Waits a display frame at a time until `done` holds (at most 3 s).
    static func until(_ done: @MainActor () -> Bool) async {
        for _ in 0..<180 where !done() { try? await Task.sleep(for: .seconds(1.0 / 60)) }
    }

    /// TEMP: the carried thing's size in the bot's hold: the prototype's landing start, `land` from scale .35 (core.js:762).
    static let heldScale: CGFloat = 0.35

    /// The carried thing: at its old place at full size (held 0), under the bot at `heldScale` (held 1). Held, it
    /// rides with the bot on the bot's own spring. Native choice: the prototype's `carry` is a follower spring
    /// (SYSTEMS.md: .20 s, targeting the bot); here the rise into the hold is on `carry` and the ride is rigid.
    private func carried(_ c: Carried, bot p: CGPoint) -> some View {
        // In scroll-content coordinates: where it was set down moves with the home's scroll (the clamp of a column
        // coming down, a tour scroll) until it rises into the hold.
        let h = tour.held, z = BotView.diameter * tour.botScale, r = c.rect(at: pop.scroll)
        let hold = CGPoint(x: p.x + tour.bow.width, y: p.y + tour.bow.height + z / 2 + r.height * Self.heldScale / 2)
        let at = CGPoint(x: r.midX + (hold.x - r.midX) * h, y: r.midY + (hold.y - r.midY) * h)
        let _ = MotionProbe.shared.log(".o-carried", CGRect(x: at.x - r.width / 2, y: at.y - r.height / 2, width: r.width, height: r.height), opacity: 1)
        return RowView(row: c.row)
            .frame(width: r.width, height: r.height)
            .scaleEffect(1 + (Self.heldScale - 1) * h)
            .position(at)
            .allowsHitTesting(false)
            .transition(.opacity)
    }

    private var isPlacing: Bool { if case .placing = model.session.phase { return true } else { return false } }

    /// The bot in flight: from its rest (HomeScreen's place) to the stage's bot (StageLook reports it) and back.
    @ViewBuilder private func travellingBot(_ geo: GeometryProxy) -> some View {
        Color.clear
            .onAppear { homeSize = geo.size; homeOrigin = geo.frame(in: .global).origin }
            .onChange(of: geo.size) { homeSize = geo.size; homeOrigin = geo.frame(in: .global).origin }
        // Under the bot: the carried thing, from the moment its pop has closed into its old place.
        if let c = tour.carried { carried(c, bot: tour.bot ?? rest) }
        if let p = tour.bot {
            BotView().scaleEffect(tour.botScale).position(p).offset(tour.bow).allowsHitTesting(false)
        } else if travelling {
            let d = BotView.diameter, rest = BotView.rest(in: geo.size)
            let g = geo.frame(in: .global)
            let stage = stageBot.map { CGPoint(x: $0.x - g.minX, y: $0.y - g.minY) }
                ?? CGPoint(x: Tokens.Space.gutter + d * StageLayout.botScale / 2, y: geo.size.height * StageLayout.lyricTop + StageLayout.lineMid)
            BotView()
                .scaleEffect(atStage ? StageLayout.botScale : 1)
                .position(atStage ? stage : rest)
                .offset(stageBow)
                .allowsHitTesting(false)
        }
    }
}

/// The bot's one line in its bubble (Surfaces.botSay), with "Geri al" while the last placing can be undone.
/// It lives as the prototype's floating line does (floatSay / hushFloat): it comes with each new line and leaves on
/// the next touch or scroll of the home (after `hushAfter`), when a pop or the stage opens; it leaves as it came (quick:
/// fade and 6 pt down), and nothing replaces it but the bot.
struct BotLineView: View {
    @Environment(AppModel.self) private var model
    var on = true

    var body: some View {
        if let line = model.session.line, on {
            let s = Tokens.Surfaces.botSay
            HStack(alignment: .firstTextBaseline, spacing: s.padding[1]) {
                Text(Words.bot(line))
                    .modifier(TextRoleModifier(role: Tokens.Text.sayFloat))
                    .foregroundStyle(s.text!.resolve(Tokens.Palette.fg).color)
                    .fixedSize(horizontal: false, vertical: true)
                if model.session.canUndo {
                    Button(String(localized: "bot.undo")) { withAnimation(Anim.spring(Tokens.Motion.settle)) { model.send(.undo) } }
                        .modifier(TextRoleModifier(role: Tokens.Text.sayFloat))
                        .foregroundStyle(Tokens.Palette.accent.color)
                }
            }
            .padding(EdgeInsets(top: s.padding[0], leading: s.padding[3], bottom: s.padding[2], trailing: s.padding[1]))
            .background(Plate(surface: s))
            .transition(.opacity.combined(with: .offset(y: Self.drop)))
        }
    }

    /// TEMP (not in the tokens): the gap between the floating line and the resting bot's top, core.css:389
    /// (bottom: 24px + safe-b + bot-size + 10px). The measured Surfaces.botSay origin gave 10.4.
    static let lineAboveBot: CGFloat = 10
    /// Prototype `.o-say.is-float`: translateY(6px) while off.
    static let drop: CGFloat = 6
    /// Prototype pointerdown rule: a touch hushes the line once it has shown this long (s).
    static let hushAfter: Double = 0.4
}
