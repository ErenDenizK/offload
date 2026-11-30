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
    /// The tour after placing (Home/Tour.swift) and the pop controller whose source frames it reads.
    @State private var tour = TourState()
    @State private var pop = PopController()
    @State private var homeSize: CGSize = .zero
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
        let state = model.session.state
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
                                // The outcome re-lays the list on the settle spring (rows move, appear, leave).
                                withAnimation(Anim.spring(Tokens.Motion.settle)) { model.send(.choose(id, action)) }
                                // Prototype botFeel: a closed thing, share or work → the settled breath; a dropped one → a nod.
                                if let g = Self.gesture(action) { BotCue.play(g, after: Self.nodDelay) }
                            },
                            controller: pop,
                            onBot: { model.beginListening(voice: true) },
                            onBotLong: { showSettings = true },
                            restingBot: !stageOpen && !travelling && tour.bot == nil)
                    .environment(\.tour, tour)
                    // Any touch during the tour finishes it at once (prototype: tap or scroll ends the tour).
                    .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in if tour.active { tour.cut += 1 } }, including: tour.active ? .all : .subviews)
            }
            .ignoresSafeArea(.keyboard)
            .overlay(alignment: .bottomTrailing) {
                // The bot's one line floats above the resting bot (Surfaces.botSay: its right edge and its bottom at
                // the frame's distances from the screen edges).
                let f = Tokens.Layout.frame, s = Tokens.Surfaces.botSay, o = s.origin ?? .zero
                BotLineView()
                    .padding(.leading, Tokens.Space.gutter)
                    .padding(.trailing, f.width - o.x - s.size[0].pt)
                    .padding(.bottom, -o.y - s.size[1].pt)
            }
            .overlay(alignment: .topTrailing) {
                // TEMP (until Eren picks the real entry, BUILD_LOG open questions): a quiet glyph at the top-right.
                Button { showSettings = true } label: {
                    Image(systemName: "gearshape")
                        .font(Tokens.Text.rowMeta.font)
                        .foregroundStyle(Tokens.Surfaces.headerDate.text!.resolve(Tokens.Palette.fg3).color)
                        .frame(width: Tokens.Surfaces.ctl.size[0].pt, height: Tokens.Surfaces.ctl.size[1].pt)
                        .contentShape(Rectangle())
                }
                .padding(.trailing, Tokens.Space.gutter - (Tokens.Surfaces.ctl.size[0].pt - Tokens.TypeScale.body) / 2)
                .accessibilityLabel(String(localized: "home.settings"))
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
            let added = p.added.map(\.rawValue), changed = p.changed.map(\.rawValue)
            // The new things wait clear until the bot brings them (they are in the state already).
            tour.pending = Set(added); tour.glowAt = [:]; tour.active = !(added + changed).isEmpty
            Task {
                try? await Task.sleep(for: .seconds(Self.heardHold(rows: added.count + changed.count)))
                if tour.active { await runTour(added: added, changed: changed) } else { showingHeard = false }
                BotCue.play(.settled, after: Self.nodDelay)   // placing held (prototype endTour → settle "held")
            }
        }
        .onChange(of: stageOpen) {
            // Leaving for a tour, the bot goes from the stage to the first thing, not home (runTour carries it).
            guard !reduceMotion, !(tour.active && !stageOpen) else { atStage = stageOpen; return }
            travelling = true
            withAnimation(Anim.spring(Tokens.Motion.travel), completionCriteria: .logicallyComplete) {
                atStage = stageOpen
            } completion: { travelling = false; BotCue.play(.settle) }   // arrival (prototype botTravel → settle)
        }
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

    /// The tour (prototype `place`): home order, up to five visits, the rest in one sweep, then the bot goes home.
    private func runTour(added: [String], changed: [String]) async {
        let cutAt = tour.cut
        var alive: Bool { tour.cut == cutAt }
        let d = Tokens.Surfaces.bot.size[0].pt
        // Out from the stage: the tour bot starts where the stage's bot is, at the stage's scale.
        tour.bot = stageBot.map { CGPoint(x: $0.x - homeOrigin.x, y: $0.y - homeOrigin.y) } ?? rest
        tour.botScale = StageLayout.botScale
        showingHeard = false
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
            withAnimation(Anim.spring(Tokens.Motion.travel)) { tour.bot = target; tour.botScale = s }
            try? await Task.sleep(for: .seconds(Self.springSettle(Tokens.Motion.travel) * 0.8))
            guard alive else { break }
            if tour.pending.contains(id) {
                // Jump (unanimated) to the bot, then land from there on its own transaction.
                tour.from[id] = CGSize(width: target.x - r.midX, height: target.y - r.midY)
                try? await Task.sleep(for: .seconds(1.0 / 60))
                withAnimation(Anim.spring(Tokens.Motion.land)) { _ = tour.pending.remove(id) }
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
        }
        tour.focus = nil
        // Home: the bot travels back to its rest, then the resting bot takes over.
        withAnimation(Anim.spring(Tokens.Motion.travel), completionCriteria: .logicallyComplete) {
            tour.bot = rest; tour.botScale = 1
        } completion: {
            tour.bot = nil; tour.active = false
        }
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

    private var rest: CGPoint {
        let f = Tokens.Layout.frame, b = Tokens.Surfaces.bot, o = b.offset, d = b.size[0].pt
        return CGPoint(x: homeSize.width - (f.width - o.width - d) - d / 2, y: homeSize.height - (f.height - o.height - d) - d / 2)
    }

    private var isPlacing: Bool { if case .placing = model.session.phase { return true } else { return false } }

    /// The bot in flight: from its rest (HomeScreen's place) to the stage's bot (StageLook reports it) and back.
    @ViewBuilder private func travellingBot(_ geo: GeometryProxy) -> some View {
        Color.clear
            .onAppear { homeSize = geo.size; homeOrigin = geo.frame(in: .global).origin }
            .onChange(of: geo.size) { homeSize = geo.size; homeOrigin = geo.frame(in: .global).origin }
        if let p = tour.bot {
            BotView().scaleEffect(tour.botScale).position(p).allowsHitTesting(false)
        } else if travelling {
            let f = Tokens.Layout.frame, b = Tokens.Surfaces.bot, o = b.offset, d = b.size[0].pt
            let rest = CGPoint(x: geo.size.width - (f.width - o.width - d) - d / 2, y: geo.size.height - (f.height - o.height - d) - d / 2)
            let g = geo.frame(in: .global)
            let stage = stageBot.map { CGPoint(x: $0.x - g.minX, y: $0.y - g.minY) }
                ?? CGPoint(x: Tokens.Space.gutter + d * StageLayout.botScale / 2, y: geo.size.height * StageLayout.lyricTop + StageLayout.lineMid)
            BotView()
                .scaleEffect(atStage ? StageLayout.botScale : 1)
                .position(atStage ? stage : rest)
                .allowsHitTesting(false)
        }
    }
}

/// The bot's one line in its bubble (Surfaces.botSay), with "Geri al" while the last placing can be undone.
struct BotLineView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let line = model.session.line {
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
            .transition(.opacity.combined(with: .scale(scale: Tokens.Press.scale, anchor: .bottomTrailing)))
        }
    }
}
