import SwiftUI
import OffloadCore

/// What the stage shows (design_spec §5.10). The app's StageView fills it from the Session; the Gallery from
/// design/fixtures/stage.json. Pure: no state of its own besides the hint's breath.
struct StageModel {
    /// `wait`: the mic is off after a silence; the talk so far fills the stage, the bot last (prototype waiting()).
    enum Phase { case listen, speak, think, ask, heard, typing, wait }
    var phase: Phase
    /// Earlier lines (oldest first, 20 pt) and the current one (30 pt); `caught` are the words understood (drawn on
    /// the ground). `opacity` overrides the step by distance (the fixtures carry the page's own value).
    var earlier: [Lyric] = []
    var current: Lyric? = nil
    var botLine: String? = nil
    /// §94.6: a proposal's reasons (what the draft changes), under the question in the small, dim style, after a gap.
    var reasons: String? = nil
    var heard: [(area: Tokens.AreaKey, title: String, place: String)] = []
    /// §90: what the turn kept, corrected or forgot about him, one line each in the app's own words; "Unut" on the
    /// first two.
    var kept: [(text: String, forget: (() -> Void)?)] = []
    var ask: [MenuItem] = []
    /// A quiet line under the block (a speech problem, the Turkish model downloading).
    var note: String? = nil
    /// The words in `note` that open the app's page in the phone's settings (a refused permission).
    var noteLink: String? = nil
    var talkLit = false
    var keyLit = false
    /// The lyric dimmed while the bot thinks and asks (Surfaces.lyricDim).
    var dim = false
    /// The earlier exchanges of this talk (prototype .o-stage-past / exchangesHTML): what he said and what the bot
    /// answered, oldest first, the last six; the exchange on screen now is not among them.
    var past: [PastExchange] = []
    /// What he said in the exchange on screen (the column shows it above the bot's answer).
    var saidNow: String? = nil
    /// 5.1: the bot's VoiceOver name, what touching it does in this phase (nil while it thinks: hidden).
    var botLabel: String? = String(localized: "stage.close")
}

struct PastExchange: Hashable {
    var said: String
    var answers: [String]
    /// When he said it and when the bot answered (nil for lines restored from a snapshot): the day heading and the
    /// answer's time (prototype exchangesHTML: o-ex-day, o-ex-line <b>at</b>).
    var at: Now? = nil
    var rows: [HeardRow] = []
    var answerAt: Now? = nil
    /// The day heading shown before it (StageLook.dayHeads), nil when its day is the one before's.
    var day: String? = nil
}

/// A thing a turn heard, with its place (the stage's heard rows, the past's rows).
struct HeardRow: Hashable {
    var area: Tokens.AreaKey
    var title: String
    var place: String
}

struct Lyric {
    var text: String
    var caught: [Range<String.Index>] = []
    var opacity: Double? = nil
}

/// Marks the caught runs for the highlight renderer.
struct Caught: TextAttribute {}

/// "Aydınlık zemin": a ground with round ends behind the caught runs, in em of the lyric size (Tokens.Highlight).
struct HighlightRenderer: TextRenderer, Animatable {
    let ground: Color
    let size: CGFloat
    /// The ground grows across each caught run from its start (prototype --kil-p 0 → 1, on `stack`).
    var grow: Double = 1
    var animatableData: Double { get { grow } set { grow = newValue } }
    func draw(layout: Text.Layout, in ctx: inout GraphicsContext) {
        let H = Tokens.Highlight.self
        for line in layout {
            for run in line where run[Caught.self] != nil && grow > 0 {
                var r = run.typographicBounds.rect.insetBy(dx: -H.padXEm * size, dy: H.bodyInsetEm * size / 2)
                r.size.width = max(r.height, r.width * grow)
                ctx.fill(Path(roundedRect: r, cornerRadius: H.radiusEm * size * 2, style: .continuous), with: .color(ground))
            }
            for run in line { ctx.draw(run) }
        }
    }
}

struct StageLook: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The bot's line and the heard rows rise in; with Reduce Motion they only fade (access A7).
    private var riseIn: AnyTransition { reduceMotion ? .opacity : .opacity.combined(with: .offset(y: Tokens.Motion.MenuStep.rise)) }
    @Environment(\.world) private var world
    let model: StageModel
    let size: CGSize
    var choose: (Action?) -> Void = { _ in }
    /// The line being typed, drawn in the current line's place (the app's text field).
    var editor: AnyView? = nil
    var onKey: () -> Void = {}
    var onTalk: () -> Void = {}
    var onBot: () -> Void = {}
    /// Settings, from the resting bar once dictation has stopped (§60: settings on the left, keyboard and mic right).
    var onSettings: (() -> Void)? = nil
    /// False while the home's travelling bot flies in or out (HomeView): one bot on screen, never two.
    var drawsBot = true
    /// The stage bot's centre in global space, for the travelling bot to fly to and from.
    var onBotCenter: (CGPoint) -> Void = { _ in }
    /// The first heard row's frame in global space: the one thing a turn placed is lifted from there (carry one).
    var onHeardFrame: (CGRect) -> Void = { _ in }
    @State private var breathe = false
    /// The caught grounds' growth: 0 → 1 on `stack` whenever the current line's caught runs change.
    @State private var grow: Double = 1
    @State private var hintIn = false
    /// Round 6's thinking state (behind `-thinkingProps`): one wait per think, kept after the answer while its prop goes home.
    @State private var wait: ThinkingWait?
    @State private var blockHeight: CGFloat = 0
    /// The current line's top inside the block (the bot drops to it, not to the block's end).
    @State private var currentTop: CGFloat = 0
    /// The bot's slot at the end of the talk column (wait / ask): its centre in this view's space.
    @State private var slot: CGPoint = .zero
    /// The keyboard's height over the stage: the controls ride above it; the lyric stays where it is.
    var keyboard: CGFloat = 0

    private var hasCurrent: Bool { model.current != nil || editor != nil }

    /// With a current line, the bot drops to it (the current line is last in the block).
    private var botDrop: CGFloat {
        guard hasCurrent, model.phase == .speak || model.phase == .typing else { return 0 }
        return max(0, currentTop)
    }

    /// The prototype's stage bot (stageX / lineMid): scale .8, centred gutter + size·.8/2 across, line-mid down.
    private var botOrigin: CGPoint {
        let b = BotView.diameter, k = StageLayout.botScale
        return CGPoint(x: Tokens.Space.gutter + b * k / 2 - b / 2,
                       y: size.height * StageLayout.lyricTop + StageLayout.lineMid - b / 2 + botDrop)
    }
    /// The rig's mood for the phase (prototype botSet: listen, think, speak; typing attends).
    private var botMood: BotMood {
        switch model.phase {
        case .listen, .speak: return .listen
        case .think: return .think
        case .ask, .heard: return .speak
        case .typing: return .attend
        case .wait: return .wait   // prototype botSet('wait')
        }
    }
    private var controlsOn: Bool { [.listen, .speak, .typing, .wait].contains(model.phase) }

    /// The text column: the theme's x (gutter + the prototype's 56 pt bot at Tokens.Stage.Bot.scale + its gap), moved
    /// right by however much wider the native stage bot is (botGrow; it keeps its rest size, §62), so the gap stays.
    private var x: CGFloat {
        let theme = BotView.diameter / NativeChoices.botGrow * Tokens.Stage.Bot.scale
        return (Tokens.Surfaces.stageSay.origin?.x ?? 0) + BotView.diameter * StageLayout.botScale - theme
    }

    var body: some View {
        let St = Tokens.Stage.self
        ZStack(alignment: .topLeading) {
            if !columnMode {
            VStack(alignment: .leading, spacing: St.lyricGap) {
                let n = model.earlier.count + (hasCurrent ? 1 : 0)
                ForEach(Array(model.earlier.enumerated()), id: \.offset) { i, l in
                    lyric(l, line: St.lyricPrevious, distance: n - 1 - i)
                        .transition(.opacity)
                }
                Group {
                    if let editor { editor }
                    else if let c = model.current {
                        // Words arrive as he says them: each new part fades in (the text interpolates on `quick`).
                        lyric(c, line: St.lyricCurrent, distance: 0, grow: grow)
                            .contentTransition(.interpolate)
                            .animation(Anim.spring(Tokens.Motion.quick), value: c.text)
                            .onChange(of: c.caught.count, initial: true) { old, new in
                                guard new > 0, old != new || grow == 1 else { return }
                                grow = 0
                                withAnimation(Anim.spring(Tokens.Motion.stack)) { grow = 1 }
                            }
                    }
                }
                .onGeometryChange(for: CGFloat.self, of: { $0.frame(in: .named("stageBlock")).minY }) { currentTop = $0 }
                if let line = model.botLine {
                    Text(verbatim: line).modifier(TextRoleModifier(role: St.botLine.role))
                        .foregroundStyle(world.repaint(St.botLine.color).color)
                        .fixedSize(horizontal: false, vertical: true)
                        .transition(riseIn)
                }
                if let reasons = model.reasons { reasonsText(reasons).transition(riseIn) }
                if !model.kept.isEmpty {
                    VStack(alignment: .leading, spacing: Tokens.Gap.Today.rowToRow) {
                        ForEach(Array(model.kept.enumerated()), id: \.offset) { _, k in keptLine(k) }
                    }
                    .transition(riseIn)
                }
                // The lead's layout (e): the rows wait while a thinking prop is still in the bot's column.
                if !model.heard.isEmpty, wait?.gate.clear ?? true {
                    VStack(spacing: Tokens.Gap.Today.rowToRow) {
                        ForEach(Array(model.heard.enumerated()), id: \.offset) { i, h in
                            heardRow(h).onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) { if i == 0 { onHeardFrame($0) } }
                        }
                    }
                    .padding(.leading, Tokens.Space.gutter - x)
                    .transition(riseIn)
                }
                if !model.ask.isEmpty {
                    MenuView(items: model.ask, textInset: StageLayout.askTextInset, choose: choose)
                    Text(String(localized: "pop.orSay")).modifier(TextRoleModifier(role: Tokens.Text.menuOr))
                        .foregroundStyle(world.resolve(Tokens.Surfaces.menuOr.text!, area: world.palette.fg).color)
                        .frame(minHeight: Tokens.Surfaces.menuOr.size[2].pt)
                }
                if let note = model.note {
                    // Under the listen hint when it shows (the hint takes the first line's place).
                    if model.phase == .listen { Color.clear.frame(height: Tokens.Stage.Hint.role.lineHeight ?? Tokens.Stage.Hint.role.size) }
                    noteText(note).fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(width: size.width - x - Tokens.Space.gutter, alignment: .leading)
            .coordinateSpace(.named("stageBlock"))
            .opacity(model.dim ? Tokens.Surfaces.lyricDim.opacity : 1)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { blockHeight = $0 }
            .offset(x: x, y: size.height * StageLayout.lyricTop)
            }

            // Under the bot: the column's scroll view covers the stage and took the bot's taps (wait, ask).
            if !model.past.isEmpty, !columnMode { pastPanel }
            if columnMode { askColumn }

            // The bot at the left, level with the line being said (the first line when nothing is said yet).
            BotView(mood: botMood, thinking: wait)
                .scaleEffect(StageLayout.botScale)
                .onChange(of: model.phase == .think, initial: true) { _, thinking in
                    guard ThinkingWait.enabled else { return }
                    if thinking { wait = ThinkingWait(reduceMotion: reduceMotion || A11y.forceReduceMotion) } else { wait?.answer() }
                }
                .opacity(drawsBot ? 1 : 0)
                .onGeometryChange(for: CGPoint.self, of: { g in let f = g.frame(in: .global); return CGPoint(x: f.midX, y: f.midY) }) { onBotCenter($0) }
                .pressTap(enabled: model.phase != .think, onBot)   // 4.4: no press while it thinks
                .accessibilityLabel(model.botLabel ?? "")
                .accessibilityIdentifier("stage.bot")   // UI tests: the stage's bot
                .accessibilityRepresentation { if let l = model.botLabel { Button(l, action: onBot).accessibilityIdentifier("stage.bot") } }   // 5.1: nothing to read while it thinks
                .offset(x: columnMode ? slotOrigin.x : botOrigin.x, y: columnMode ? slotOrigin.y : botOrigin.y)
                .animation(Anim.spring(Tokens.Motion.travel), value: botDrop)
                .animation(Anim.spring(Tokens.Motion.travel), value: columnMode)
                .animation(Anim.spring(Tokens.Motion.travel), value: slot)

            if model.phase == .listen {
                let H = St.Hint.self
                Text(verbatim: H.text).modifier(TextRoleModifier(role: H.role))
                    .foregroundStyle(world.repaint(H.color).color)
                    .opacity(hintIn ? (breathe ? H.minOpacity : H.maxOpacity) : 0)
                    .offset(x: x, y: size.height * StageLayout.lyricTop)
                    .onAppear {
                        withAnimation(.easeOut(duration: H.fadeIn)) { hintIn = true }
                        withAnimation(.timingCurve(H.easing.0, H.easing.1, H.easing.2, H.easing.3, duration: H.period / 2)
                            .delay(H.fadeIn).repeatForever(autoreverses: true)) { breathe = true }
                    }
                    .accessibilityHidden(true)
            }


            controls
                .opacity(controlsOn ? 1 : 0)
                .offset(y: controlsOn ? 0 : Tokens.Surfaces.controls.offset.height)
                .allowsHitTesting(controlsOn)
                .animation(Anim.spring(Tokens.Motion.quick), value: controlsOn)
                .frame(width: size.width, height: size.height, alignment: .bottomTrailing)
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .coordinateSpace(.named("stageLook"))
        .animation(Anim.spring(Tokens.Motion.travel), value: columnMode)
        .animation(Anim.spring(Tokens.Motion.settle), value: model.earlier.count)
        .animation(Anim.spring(Tokens.Motion.quick), value: model.botLine)
        .animation(Anim.spring(Tokens.Motion.settle), value: model.heard.count)
    }

    /// D70 #3 / T80 #2, the prototype's wait phase (core.js waiting, .o-stage-past.is-on): when listening has ended
    /// and the bot answers or asks, the talk fills the stage as one column that scrolls, newest at the bottom: the
    /// earlier exchanges, what he just said, then the bot as the last item with its line and the choices beside it.
    /// While he speaks the past recedes to the band above the lyric (pastPanel).
    private var columnMode: Bool { model.phase == .ask || model.phase == .wait }

    /// The bot's place when it sits at the end of the column (its slot, kept inside the column's visible area).
    private var slotOrigin: CGPoint {
        let b = BotView.diameter, top = Self.pastTop + b * StageLayout.botScale / 2
        let bottom = size.height - Self.columnBottom - b * StageLayout.botScale / 2
        return CGPoint(x: slot.x - b / 2, y: min(bottom, max(top, slot.y)) - b / 2)
    }

    private var askColumn: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                columnPast
                columnTail
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollIndicators(.hidden)
        .defaultScrollAnchor(.bottom)
        .mask { fadeMask }
        .padding(.horizontal, Tokens.Space.gutter)
        .frame(width: size.width, height: max(0, size.height - Self.pastTop - Self.columnBottom))
        .offset(y: Self.pastTop)
        .transition(.opacity)
    }

    private var fadeMask: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: Self.pastFadeTop)
            Color.black
            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: Self.pastFadeBottom)
        }
    }

    /// The earlier exchanges and what he just said, at the stage's text column.
    @ViewBuilder private var columnPast: some View {
        let U = Tokens.Space.u, inset = x - Tokens.Space.gutter
        ForEach(Array(model.past.suffix(Self.pastMax).enumerated()), id: \.offset) { i, e in
            exchange(e)
                .padding(.top, i == 0 ? Self.pastPadTop : U * 7)
                .padding(.leading, inset)
        }
        if let said = model.saidNow, !said.isEmpty {
            saidText(said)
                .padding(.top, model.past.isEmpty ? Self.pastPadTop : U * 7)
                .padding(.leading, inset)
        }
    }

    private func saidText(_ t: String) -> some View {
        Text(verbatim: t).modifier(TextRoleModifier(role: Tokens.Stage.lyricPrevious.role))
            .foregroundStyle(world.palette.fg2.color)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func exchange(_ e: PastExchange) -> some View {
        VStack(alignment: .leading, spacing: Tokens.Space.u * 2.5) {
            if let day = e.day {
                Text(verbatim: day).modifier(TextRoleModifier(role: Tokens.Text.rowMeta)).foregroundStyle(world.palette.fg3.color)
            }
            saidText(e.said)
            ForEach(Array(e.answers.enumerated()), id: \.offset) { i, a in
                // The answer's time in bold before its first line (prototype .o-ex-line <b>at</b>).
                let time = i == 0 ? (e.answerAt ?? e.at).map { Text(verbatim: $0.time.hhmm + "  ").bold() } : nil
                ((time ?? Text(verbatim: "")) + Text(verbatim: a)).modifier(TextRoleModifier(role: Tokens.Text.popSay))
                    .foregroundStyle(world.palette.fg2.color)
            }
            ForEach(Array(e.rows.enumerated()), id: \.offset) { _, r in heardRow((area: r.area, title: r.title, place: r.place), landed: true) }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    /// The day heading before an exchange when its day differs from the one before (prototype o-ex-day): today,
    /// yesterday, else the weekday and date. Restored lines (no time) have none.
    static func dayHeads(_ past: [PastExchange], now: Now) -> [String?] {
        var last: Day? = nil
        return past.map { e in
            guard let d = e.at?.day, d != last else { return nil }
            last = d
            if d == now.day { return String(localized: "day.today") }
            if d == now.day.adding(days: -1) { return String(localized: "day.yesterday") }
            return Words.weekday(d) + " " + Words.dayMonth(d)
        }
    }

    /// The tail (prototype .o-wait-tail): the bot's slot, then its line and the choices beside it.
    private var columnTail: some View {
        let St = Tokens.Stage.self, U = Tokens.Space.u, d = BotView.diameter * StageLayout.botScale
        let lineH = St.botLine.role.lineHeight ?? St.botLine.role.size
        return HStack(alignment: .top, spacing: U * 3) {
            Color.clear.frame(width: d, height: d)
                .onGeometryChange(for: CGPoint.self, of: { g in let f = g.frame(in: .named("stageLook")); return CGPoint(x: f.midX, y: f.midY) }) { slot = $0 }
            VStack(alignment: .leading, spacing: St.lyricGap) {
                if let line = model.botLine {
                    Text(verbatim: line).modifier(TextRoleModifier(role: St.botLine.role))
                        .foregroundStyle(world.repaint(St.botLine.color).color).fixedSize(horizontal: false, vertical: true)
                }
                if let reasons = model.reasons { reasonsText(reasons) }
                if !model.ask.isEmpty {
                    MenuView(items: model.ask, textInset: StageLayout.askTextInset, choose: choose)
                    Text(String(localized: "pop.orSay")).modifier(TextRoleModifier(role: Tokens.Text.menuOr))
                        .foregroundStyle(world.resolve(Tokens.Surfaces.menuOr.text!, area: world.palette.fg).color)
                        .frame(minHeight: Tokens.Surfaces.menuOr.size[2].pt)
                }
                if let note = model.note { noteText(note) }
            }
            .padding(.top, max(0, d / 2 - lineH / 2))
        }
        .padding(.top, U * 8)
        .padding(.bottom, U * 2)
    }

    /// §94.6: the reasons under a proposal's question: the small meta role in the hint's tone, a gap above.
    private func reasonsText(_ reasons: String) -> some View {
        Text(verbatim: reasons).modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
            .foregroundStyle(world.repaint(Tokens.Stage.Hint.color).color)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, Tokens.Space.u * 2)
    }

    /// The quiet line under the block. Under the typed field (a speech problem, the model downloading) it is a helper
    /// at the bot line's size and tone; on the wait it stays the small hint under the bot's line. `noteLink` is
    /// underlined and opens the app's page in the phone's settings.
    private func noteText(_ note: String) -> some View {
        let St = Tokens.Stage.self
        let helper = model.phase != .wait
        var a = AttributedString(note)
        if let words = model.noteLink, let r = a.range(of: words) {
            a[r].link = URL(string: UIApplication.openSettingsURLString)
            a[r].underlineStyle = .single
        }
        let color = world.repaint(helper ? St.botLine.color : St.Hint.color).color
        return Text(a).modifier(TextRoleModifier(role: helper ? St.botLine.role : Tokens.Text.rowMeta))
            .foregroundStyle(color)
            .tint(color)
    }

    /// Prototype .o-stage-past bottom: 84 px above the safe bottom (the controls' strip).
    static let columnBottom: CGFloat = 84

    /// The talk so far above the lyric (prototype .o-stage-past): from 24 pt under the top to the lyric's top, it
    /// scrolls on its own, starts at its newest exchange, and dissolves at its top (64 pt) and bottom (12 pt) edges.
    /// Said: the lyric's earlier-line role in fg-2; the bot's answers: the pop's sentence role in fg-2.
    private var pastPanel: some View {
        let St = Tokens.Stage.self, P = world.palette, U = Tokens.Space.u
        let top = Self.pastTop, bottom = size.height * StageLayout.lyricTop - St.lyricGap
        return ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(model.past.suffix(Self.pastMax).enumerated()), id: \.offset) { i, x in
                    VStack(alignment: .leading, spacing: U * 2.5) {
                        Text(verbatim: x.said).modifier(TextRoleModifier(role: St.lyricPrevious.role))
                            .foregroundStyle(P.fg2.color)
                        ForEach(Array(x.answers.enumerated()), id: \.offset) { _, a in
                            Text(verbatim: a).modifier(TextRoleModifier(role: Tokens.Text.popSay))
                                .foregroundStyle(P.fg2.color)
                        }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, i == 0 ? Self.pastPadTop : U * 7)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, Self.pastFadeBottom)
        }
        .scrollIndicators(.hidden)
        .defaultScrollAnchor(.bottom)
        .mask {
            VStack(spacing: 0) {
                LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: Self.pastFadeTop)
                Color.black
                LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: Self.pastFadeBottom)
            }
        }
        .frame(width: size.width - x - Tokens.Space.gutter, height: max(0, bottom - top))
        .offset(x: x, y: top)
        .transition(.opacity)
    }

    /// Prototype .o-stage-past: top 24 px under the safe top (this view starts at it), its inner padding-top 28,
    /// the mask's 64 and 12, six exchanges (exchangesHTML slice(-6)).
    static let pastTop: CGFloat = 24
    static let pastPadTop: CGFloat = 28
    static let pastFadeTop: CGFloat = 64
    static let pastFadeBottom: CGFloat = 12
    static let pastMax = 6

    private func lyric(_ l: Lyric, line: Tokens.Stage.Line, distance: Int, grow: Double = 1) -> some View {
        let caught = distance == 0 ? Tokens.Stage.caughtNewest : Tokens.Stage.caughtEarlier
        var t = Text(verbatim: "")
        var cursor = l.text.startIndex
        for r in l.caught.sorted(by: { $0.lowerBound < $1.lowerBound }) where r.lowerBound >= cursor {
            t = t + Text(verbatim: String(l.text[cursor..<r.lowerBound]))
            t = t + Text(verbatim: String(l.text[r])).customAttribute(Caught()).foregroundStyle(world.repaint(caught.color).color)
            cursor = r.upperBound
        }
        t = t + Text(verbatim: String(l.text[cursor...]))
        let shadow = caught.shadow
        return t
            .modifier(TextRoleModifier(role: line.role))
            .foregroundStyle(world.repaint(line.color).color)
            // The highlight ground as emitted: the prototype's apricot for every area (lead ruling).
            .textRenderer(HighlightRenderer(ground: world.derive(.highlightGround, world.palette.accent).color, size: line.role.size, grow: grow))
            .shadow(color: l.caught.isEmpty ? .clear : (shadow.map { world.repaint($0.color).color } ?? .clear), radius: (shadow?.blur ?? 0) / 2,
                    x: shadow?.x ?? 0, y: shadow?.y ?? 0)
            .opacity(l.opacity ?? Tokens.Stage.lyricOpacity(distance: distance))
            .fixedSize(horizontal: false, vertical: true)
    }

    /// One kept line: the words, quiet, and "Unut" as a small plate he can touch (44 pt high).
    private func keptLine(_ k: (text: String, forget: (() -> Void)?)) -> some View {
        let S = Tokens.Surfaces.self
        return HStack(alignment: .center, spacing: S.heardRow.gap) {
            Text(verbatim: k.text).modifier(TextRoleModifier(role: Tokens.Text.rowTitle))
                .foregroundStyle(world.palette.fg2.color)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let forget = k.forget {
                Button(action: forget) {
                    Text(String(localized: "settings.knows.forget")).modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                        .foregroundStyle(world.palette.fg.color)
                        .padding(.horizontal, S.heardRow.padding[1])
                        .frame(minHeight: 32)
                        .background(Plate(surface: S.heardRow))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("stage.kept.forget")
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func heardRow(_ h: (area: Tokens.AreaKey, title: String, place: String), landed: Bool = false) -> some View {
        let S = Tokens.Surfaces.self, a = world.marks[h.area], R = Tokens.Marks.Ring.self
        return HStack(spacing: 0) {
            // Before placing, the heard thing wears the outline ring, not a filled mark. The ring's slot colour is
            // the area's mark in this world (Tokens.Marks.Ring.color, built from World.marks: WORLDS.md §3).
            // An earlier exchange's rows have landed: the filled mark (batch 3.5, D70 #19).
            Group {
                if landed { MarkView(area: h.area, state: .open) }
                else { Circle().strokeBorder(a.color, lineWidth: R.stroke).frame(width: R.diameter, height: R.diameter) }
            }
            .frame(width: R.column)
            Text(verbatim: h.title).modifier(TextRoleModifier(role: Tokens.Text.rowTitle))
                .foregroundStyle(world.resolve(S.heardTitle.text!, area: a).color)
                .padding(.leading, S.heardRow.gap)
            Spacer(minLength: 0)
            Text(verbatim: h.place).modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                .foregroundStyle(world.resolve(S.heardWhere.text!, area: a).color)
        }
        .padding(.leading, R.rowPaddingLeft)
        .padding(.trailing, S.heardRow.padding[1])
        .frame(height: R.rowHeight)
        .background(Plate(surface: S.heardRow, area: a))
    }

    private var controls: some View {
        let S = Tokens.Surfaces.self
        return HStack(spacing: S.controls.gap) {
            if model.phase == .wait, let onSettings {
                control("gearshape", lit: false, label: String(localized: "settings.title"), action: onSettings)
                    .accessibilityIdentifier("stage.settings")
                    .transition(.opacity)
            }
            Spacer(minLength: 0)
            control("keyboard", lit: model.keyLit, label: String(localized: "home.type"), action: onKey)
            control("mic.fill", lit: model.talkLit, label: String(localized: "home.speak"), action: onTalk)
        }
        .animation(Anim.spring(Tokens.Motion.quick), value: model.phase == .wait)
        .padding(.horizontal, Tokens.Space.gutter)
        .padding(.bottom, keyboard > 0 ? keyboard + Tokens.Space.gutter : -(S.controls.origin?.y ?? 0) - S.ctl.size[1].pt)
        .animation(Anim.spring(Tokens.Motion.scene), value: keyboard)
    }

    private func control(_ symbol: String, lit: Bool, label: String, action: @escaping () -> Void) -> some View {
        let S = Tokens.Surfaces.self
        return Image(systemName: symbol)
            .font(Tokens.Text.rowMeta.font)
            .foregroundStyle(world.resolve((lit ? S.ctlKeyOn : S.ctl).text!, area: world.palette.fg).color)
            .frame(width: S.ctl.size[0].pt, height: S.ctl.size[1].pt)
            .background { ZStack { Plate(surface: S.ctl); Plate(surface: S.ctlKeyOn).opacity(lit ? 1 : 0) } }
            .animation(Anim.spring(Tokens.Motion.quick), value: lit)
            .pressTap(action)
            .accessibilityLabel(label)
    }
}

/// Stage layout from the spec (§2, §5.10).
enum StageLayout {
    /// The stage's first line: the listen hint's measured y as a share of the frame (the goldens: bot, hint, first
    /// line and the heard list all start there).
    static let lyricTop: CGFloat = (Tokens.Surfaces.stageListenHint.origin?.y ?? 0) / Tokens.Layout.frame.height
    /// §62 / T85 #1: the bot keeps one size everywhere, the stage included (D81's 1.5 × is withdrawn: it broke
    /// consistency; the theme's Tokens.Stage.Bot.scale 0.8 would shrink it, so it is not used either).
    static let botScale: CGFloat = 1
    static let askTextInset: CGFloat = Tokens.Stage.askTextInset
    static let lineMid: CGFloat = Tokens.Stage.Bot.lineMid
}
