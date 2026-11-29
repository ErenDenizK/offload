import SwiftUI
import OffloadCore

/// What the stage shows (design_spec §5.10). The app's StageView fills it from the Session; the Gallery from
/// samples. Pure: no state of its own besides the hint's breath.
struct StageModel {
    enum Phase { case listen, speak, think, ask, heard, typing }
    var phase: Phase
    /// Earlier lines (20 pt) and the current one (30 pt); `caught` are the words understood (drawn on the ground).
    var earlier: [Lyric] = []
    var current: Lyric? = nil
    var botLine: String? = nil
    var heard: [(area: Tokens.AreaKey, title: String, place: String)] = []
    var ask: [MenuItem] = []
    var talkLit = false
    var keyLit = false
}

struct Lyric {
    var text: String
    var caught: [Range<String.Index>] = []
}

/// Marks the caught runs for the highlight renderer.
struct Caught: TextAttribute {}

/// "Aydınlık zemin": a ground with round ends behind the caught runs, in em of the lyric size (Tokens.Highlight).
struct HighlightRenderer: TextRenderer {
    let ground: Color
    let size: CGFloat
    func draw(layout: Text.Layout, in ctx: inout GraphicsContext) {
        let H = Tokens.Highlight.self
        for line in layout {
            for run in line where run[Caught.self] != nil {
                let r = run.typographicBounds.rect.insetBy(dx: -H.padXEm * size, dy: H.bodyInsetEm * size / 2)
                ctx.fill(Path(roundedRect: r, cornerRadius: H.radiusEm * size * 2, style: .continuous), with: .color(ground))
            }
            for run in line { ctx.draw(run) }
        }
    }
}

struct StageLook: View {
    let model: StageModel
    let size: CGSize
    var choose: (Action?) -> Void = { _ in }
    @State private var breathe = false
    @State private var blockHeight: CGFloat = 0

    /// With a current line, the bot drops to it (the current line is last in the block).
    private var botDrop: CGFloat {
        guard model.current != nil, model.botLine == nil else { return 0 }
        return max(0, blockHeight - Tokens.Surfaces.bot.size[1].pt)
    }

    private var x: CGFloat { Tokens.Surfaces.stageSay.origin?.x ?? 0 }

    var body: some View {
        let S = Tokens.Surfaces.self
        ZStack(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: Tokens.Gap.Header.sentenceToSub) {
                ForEach(Array(model.earlier.enumerated()), id: \.offset) { _, l in lyric(l, current: false) }
                if let c = model.current { lyric(c, current: true) }
                if let line = model.botLine {
                    Text(verbatim: line).modifier(TextRoleModifier(role: Tokens.Text.stageSay))
                        .foregroundStyle(S.stageSay.text!.resolve(Tokens.Palette.fg).color)
                }
                if !model.heard.isEmpty {
                    VStack(spacing: Tokens.Gap.Today.rowToRow) {
                        ForEach(Array(model.heard.enumerated()), id: \.offset) { _, h in heardRow(h) }
                    }
                    .padding(.leading, Tokens.Space.gutter - x)
                    .padding(.top, Tokens.Gap.Pop.sayToMenu)
                }
                if !model.ask.isEmpty {
                    MenuView(items: model.ask, choose: choose)
                        .padding(.top, Tokens.Gap.Pop.sayToMenu)
                    Text(String(localized: "pop.orSay")).modifier(TextRoleModifier(role: Tokens.Text.menuOr))
                        .foregroundStyle(S.menuOr.text!.resolve(Tokens.Palette.fg).color)
                        .frame(minHeight: S.menuOr.size[2].pt)
                }
            }
            .frame(width: size.width - x - Tokens.Space.gutter, alignment: .leading)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { blockHeight = $0 }
            .offset(x: x, y: size.height * StageLayout.lyricTop)

            // The bot at the left, level with the line being said (the first line when nothing is said yet).
            BotView().offset(x: Tokens.Space.gutter, y: size.height * StageLayout.lyricTop + botDrop)

            if model.phase == .listen {
                Text(String(localized: "stage.listen")).modifier(TextRoleModifier(role: StageLayout.lyricRole))
                    .foregroundStyle(S.stageListenHint.text!.resolve(Tokens.Palette.fg).color)
                    .opacity(breathe ? 1 : StageLayout.breathLow)
                    .offset(x: x, y: S.stageListenHint.origin?.y ?? 0)
                    .onAppear { withAnimation(.easeInOut(duration: StageLayout.breath).repeatForever()) { breathe = true } }
            }

            controls
                .frame(width: size.width, height: size.height, alignment: .bottomTrailing)
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }

    private func lyric(_ l: Lyric, current: Bool) -> some View {
        let S = Tokens.Surfaces.self
        let role = current ? StageLayout.lyricRole : StageLayout.earlierRole
        var a = AttributedString(l.text)
        for r in l.caught {
            if let lo = AttributedString.Index(r.lowerBound, within: a), let hi = AttributedString.Index(r.upperBound, within: a) {
                a[lo..<hi].foregroundColor = S.highlightWord.text!.resolve(Tokens.Palette.fg).color
            }
        }
        var t = Text(verbatim: "")
        var cursor = l.text.startIndex
        for r in l.caught.sorted(by: { $0.lowerBound < $1.lowerBound }) {
            t = t + Text(verbatim: String(l.text[cursor..<r.lowerBound]))
            t = t + Text(verbatim: String(l.text[r])).customAttribute(Caught())
                .foregroundStyle(S.highlightWord.text!.resolve(Tokens.Palette.fg).color)
            cursor = r.upperBound
        }
        t = t + Text(verbatim: String(l.text[cursor...]))
        return t
            .modifier(TextRoleModifier(role: role))
            .foregroundStyle((current ? S.lyricCurrent : S.lyricEarlier).text!.resolve(Tokens.Palette.fg).color)
            // The highlight ground as emitted: the prototype's apricot for every area (lead ruling).
            .textRenderer(HighlightRenderer(ground: Tokens.Derive.highlightGround(Tokens.Palette.accent).color, size: role.size))
            .fixedSize(horizontal: false, vertical: true)
    }

    private func heardRow(_ h: (area: Tokens.AreaKey, title: String, place: String)) -> some View {
        let S = Tokens.Surfaces.self, a = Tokens.areaColor(h.area)
        return HStack(spacing: S.heardRow.gap) {
            MarkView(area: h.area, state: .undated)
            Text(verbatim: h.title).modifier(TextRoleModifier(role: Tokens.Text.rowTitle))
                .foregroundStyle(S.heardTitle.text!.resolve(a).color)
            Spacer(minLength: 0)
            Text(verbatim: h.place).modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                .foregroundStyle(S.heardWhere.text!.resolve(a).color)
        }
        .padding(.horizontal, S.heardRow.padding[1])
        .frame(height: S.heardRow.size[1].pt)
        .background(Plate(surface: S.heardRow, area: a))
    }

    private var controls: some View {
        let S = Tokens.Surfaces.self
        return HStack(spacing: S.controls.gap) {
            control("keyboard", lit: model.keyLit)
            control("mic.fill", lit: model.talkLit)
        }
        .padding(.trailing, Tokens.Space.gutter)
        .padding(.bottom, -(S.controls.origin?.y ?? 0) - S.ctl.size[1].pt)
    }

    private func control(_ symbol: String, lit: Bool) -> some View {
        let S = Tokens.Surfaces.self
        return Image(systemName: symbol)
            .font(Tokens.Text.rowMeta.font)
            .foregroundStyle((lit ? S.ctlKeyOn : S.ctl).text!.resolve(Tokens.Palette.fg).color)
            .frame(width: S.ctl.size[0].pt, height: S.ctl.size[1].pt)
            .background { ZStack { Plate(surface: S.ctl); if lit { Plate(surface: S.ctlKeyOn) } } }
    }
}

/// Stage layout from the spec (§2, §5.10) and tokens; the lyric's own role is not a TextRole token yet (asked).
enum StageLayout {
    /// The stage's first line: the listen hint's measured y as a share of the frame (the goldens: bot, hint, first
    /// line and the heard list all start there).
    static let lyricTop: CGFloat = (Tokens.Surfaces.stageListenHint.origin?.y ?? 0) / Tokens.Layout.frame.height
    static let lyricRole = Tokens.TextRole(size: Tokens.TypeScale.lyric, cssWeight: Tokens.Text.headerSentence.cssWeight,
                                           lineHeight: Tokens.Surfaces.lyricWord.size[1].pt, tracking: 0)
    static let earlierRole = Tokens.TextRole(size: Tokens.TypeScale.lyricOld, cssWeight: Tokens.Text.headerSentence.cssWeight,
                                             lineHeight: Tokens.Surfaces.lyricEarlier.size[1].pt, tracking: 0)
    /// The listen hint breathes over 2.4 s (spec §7), down to this opacity (TEMP, asked).
    static let breath: Double = 2.4 / 2
    static let breathLow: Double = 0.55
}
