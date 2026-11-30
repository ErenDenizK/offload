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
    @State private var landing: [String] = []
    @State private var landed = true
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
                            onBot: { model.beginListening(voice: true) },
                            onBotLong: { showSettings = true },
                            restingBot: !stageOpen && !travelling, landing: landing, landed: landed)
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
            guard isPlacing else { return }
            showingHeard = true
            Feedback.shared.play(.land)
            let ids: [String] = { if case .placing(let p) = model.session.phase { return (p.added + p.changed).map(\.rawValue) } else { return [] } }()
            landing = ids; landed = false
            Task {
                try? await Task.sleep(for: .seconds(Self.heardHold(rows: ids.count)))
                showingHeard = false
                landed = true          // the rows come down as the stage leaves
                BotCue.play(.settled, after: Self.nodDelay)   // placing held (prototype endTour → settle "held")
            }
        }
        .onChange(of: stageOpen) {
            guard !reduceMotion else { atStage = stageOpen; return }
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

    private var isPlacing: Bool { if case .placing = model.session.phase { return true } else { return false } }

    /// The bot in flight: from its rest (HomeScreen's place) to the stage's bot (StageLook reports it) and back.
    @ViewBuilder private func travellingBot(_ geo: GeometryProxy) -> some View {
        if travelling {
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
