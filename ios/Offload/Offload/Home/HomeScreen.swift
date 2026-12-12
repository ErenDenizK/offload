import SwiftUI
import OffloadCore

/// The home column (design_spec §5): header, day line, deadline strip with its day bar, then today (the pinned work,
/// rows). Laid out from `HomeData`; scrolls natively. Groups, the waiting stack and later days join in step 7.
struct HomeScreen: View {
    @Environment(\.world) private var world
    @Environment(\.pastLineHidden) private var pastLineHidden
    @Environment(\.picking) private var picking
    let data: HomeData
    /// The height the header's top room is a share of.
    let height: CGFloat
    var stripPosition: Double = 0
    /// A fixed scroll offset in pt (the Gallery's states); nil = a normal scroll view.
    var fixedScroll: CGFloat? = nil
    /// The resting bot fades while a pop owns it (its slot is in the pop).
    var botOpacity: Double = 1
    /// A tap on a row or card: (source key, thing id). Shares and pins carry their thing's id after the colon.
    var onOpen: (String, String) -> Void = { _, _ in }
    /// The pop's source while a pop is open, and its skin's opacity (1 − ramp(p, plateSkinFade)).
    var popSource: String? = nil
    var popSkin: Double = 1
    /// The sources' frames in `popSpace`, for the pop to start from.
    var onSources: ([String: CGRect]) -> Void = { _ in }
    /// The bot is the way in (prototype: a tap opens the stage); a long press opens Settings (TEMP, asked).
    var onBot: (() -> Void)? = nil
    var onBotLong: (() -> Void)? = nil
    var onOverview: () -> Void = {}
    var onPast: () -> Void = {}
    /// The sharp copy's live scroll (every frame), for what is drawn in scroll-content coordinates outside it.
    var onScroll: ((CGFloat) -> Void)? = nil

    /// Open work and groups (the Gallery's view state at first; taps toggle them on the `stack` spring).
    var initialOpenWork = false
    var initialOpenGroups: Set<String> = []
    var initialDayOpen = false
    /// The view state both copies of the home share (HomeWithPop draws a sharp one and a blurred one): open stacks,
    /// work and day line, and the sharp copy's resting scroll. Without it the blurred copy under a pop differs.
    var shared: HomeShared? = nil
    /// Only the copy the user touches reports its parts' frames (pops and the tour start from them).
    var reports = true
    @State private var dayOpen: Bool?
    @Environment(\.botStill) private var botStill
    @Environment(\.tour) private var tour
    @State private var liveScroll = ScrollBox()
    @State private var openWork: Bool?
    @State private var openGroups: Set<String>?
    /// The column's floor: a column that gets shorter keeps its old height and comes down to the new one on `stack`,
    /// so the scroll clamp it causes runs on the same spring (prototype render FLIP, core.js:2093–2101: every element
    /// moves from where it was on screen to where it is on `stack`). Without it the scroll clamped at once.
    @State private var floor: CGFloat = 0

    private func skin(_ key: String) -> Double { key == popSource ? popSkin : 1 }
    private var workOpen: Bool { shared?.openWork ?? openWork ?? initialOpenWork }
    private var groupsOpen: Set<String> { shared?.openGroups ?? openGroups ?? initialOpenGroups }
    private var lineOpen: Bool { shared?.dayOpen ?? dayOpen ?? initialDayOpen }
    private func setWork(_ v: Bool) { if let shared { shared.openWork = v } else { openWork = v } }
    private func setGroups(_ v: Set<String>) { if let shared { shared.openGroups = v } else { openGroups = v } }
    private func setLine(_ v: Bool) { if let shared { shared.dayOpen = v } else { dayOpen = v } }
    private func toggleWork() { withAnimation(Anim.spring(Tokens.Motion.stack)) { setWork(!workOpen) } }
    private func toggle(_ g: String) {
        withAnimation(Anim.spring(Tokens.Motion.stack)) {
            var s = groupsOpen; if s.contains(g) { s.remove(g) } else { s.insert(g) }; setGroups(s)
        }
    }

    var body: some View {
        Group { if data.holdsNothing { ClockPage(data: data, height: height) } else { full } }
        .overlay(alignment: .bottomTrailing) {
            // At rest bottom-right, at the frame's distance from the right and bottom edges on any device.
            // Not drawn where it is invisible: a live rig inside the blurred copy re-rasterised the blur every frame.
            BotView(idleProps: true)
                .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) { r in if reports { IdleProps.shared.bot = r } }
                .environment(\.botStill, botStill || botOpacity == 0)
                .contentShape(Circle())
                .pressTap(hold: { onBotLong?() }) { onBot?() }
                .allowsHitTesting(onBot != nil)
                .accessibilityElement()
                .accessibilityLabel(String(localized: "home.speak"))
                .accessibilityIdentifier("home.bot")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction(named: Text(String(localized: "home.settings"))) { onBotLong?() }   // the long press
                .accessibilityHidden(onBot == nil)
                .opacity(botOpacity)
                .padding(.trailing, BotView.rightGap)
                .padding(.bottom, BotView.bottomGap)
        }
    }

    @ViewBuilder private var full: some View {
        Group {
            if let y = fixedScroll {
                let _ = shared != nil && !reports ? MotionProbe.shared.log("scroll:blurred", CGRect(x: 0, y: y, width: 0, height: 0)) : ()
                column.fixedSize(horizontal: false, vertical: true).offset(y: -y)
                    .frame(minHeight: 0, maxHeight: .infinity, alignment: .top).clipped()   // the screen's height, not the column's
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        column
                            .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { _, h in
                                if h < floor { withAnimation(Anim.spring(Tokens.Motion.stack)) { floor = h } }
                                else { var t = Transaction(); t.disablesAnimations = true; withTransaction(t) { floor = h } }
                            }
                            .modifier(ColumnFloor(height: floor))
                    }.scrollIndicators(.hidden)
                    .scrollDisabled(picking)   // the world picker's vertical drag is the fullness (§66)
                        // The resting scroll, for the blurred copy: written when the scroll comes to rest, and on every
                        // frame of a scroll that moves at rest (the clamp of a column coming down), so the blurred copy
                        // under a closing pop stays in step with the sharp one.
                        .onScrollGeometryChange(for: CGFloat.self, of: { $0.contentOffset.y + $0.contentInsets.top }) { _, y in
                            liveScroll.y = y
                            guard reports else { return }
                            IdleProps.shared.poke()   // §97: movement on the screen puts the prop away
                            onScroll?(y)
                            if liveScroll.idle, shared?.scrollY != y { shared?.scrollY = y }
                            MotionProbe.shared.log("scroll:sharp", CGRect(x: 0, y: y, width: 0, height: 0))
                        }
                        .onScrollPhaseChange { _, phase in
                            liveScroll.idle = phase == .idle
                            if phase == .idle, reports { shared?.scrollY = liveScroll.y }
                        }
                        .onChange(of: tour?.scrollTick) {
                            // The tour brings a thing to the middle of the comfortable band (prototype comfortDelta:
                            // 0.2 H … H − 170) on `travel`.
                            guard let id = tour?.scroll else { return }
                            let y = (0.2 * height + height - 170) / 2 / max(1, height)
                            if tour?.scrollInstant == true {   // §94.2: under the stage's blur, at once
                                var t = Transaction(); t.disablesAnimations = true
                                withTransaction(t) { proxy.scrollTo(id, anchor: UnitPoint(x: 0.5, y: y)) }
                            } else {
                                withAnimation(Anim.spring(Tokens.Motion.travel)) { proxy.scrollTo(id, anchor: UnitPoint(x: 0.5, y: y)) }
                            }
                        }
                }
            }
        }
        .mask(HomeFade())
        // Native choice (the prototype's frame has no status bar): the scrolling home runs on under the status bar
        // (its frame extends over the top safe area, its content keeps its place by a top margin) and dissolves there
        // over the top inset, instead of being cut at the safe area's edge. The fixed copies (blur, Gallery) are
        // unchanged: they already draw from the safe top, so they stay aligned with the scrolling one.
        .modifier(UnderStatusBar(enabled: fixedScroll == nil))
        .onChange(of: groupsOpen, initial: true) { if reports { tour?.openStacks = groupsOpen } }
        .onChange(of: tour?.focus) {
            // The tour opens the stack a thing goes into, and leaves it open (prototype visit → setStack).
            guard let id = tour?.focus else { return }
            let stacks = data.groups + (data.waiting.map { [$0] } ?? []) + data.ahead
            if let g = stacks.first(where: { $0.items.contains { $0.id == id } }), !groupsOpen.contains(g.id) { toggle(g.id) }
        }
        .coordinateSpace(.named(popSpace))
        .onPreferenceChange(PopSourceKey.self) { v in MainActor.assumeIsolated { if reports { onSources(v) } } }
        .onPreferenceChange(InkKey.self) { v in MainActor.assumeIsolated { if reports { IdleProps.shared.ink = v } } }
    }

    private var column: some View {
        let G = Tokens.Gap.self
        return VStack(alignment: .leading, spacing: 0) {
                HeaderView(date: data.date, sentence: data.sentence, sub: data.sub, height: height)
                DayLineView(entries: data.dayEntries, day: data.now.day, now: data.now.time, open: lineOpen,
                            onTap: { setLine(!lineOpen) })
                    .padding(.top, G.Header.subToDayLine)
                StripView(items: data.deadlines, barDays: data.barDays, today: data.now.day, position: stripPosition, onOpen: { onOpen("dl:" + $0, $0) }, popSource: popSource, popSkin: popSkin, onAll: onOverview,
                          onPosition: reports ? { v in shared?.stripAt = v } : nil)
                    .padding(.top, G.Home.dayLineToStrip)
                    .motionProbe("[data-k=\"dl\"]")   // follows the day line as it opens
                today.padding(.top, G.Home.stripToToday)
                // The end room (prototype .o-end): the last entry scrolls clear of the bottom fade and the bot.
                Color.clear.frame(height: Self.endRoom).allowsHitTesting(false)
        }
    }

    private var today: some View {
        let S = Tokens.Surfaces.self, G = Tokens.Gap.Today.self
        return VStack(alignment: .leading, spacing: G.rowToRow) {
            // No label over an empty today (everything moved to later days): the ahead label is then the first.
            if !data.todayEmpty {
                Text(String(localized: "section.today").uppercased(with: Words.textLocale))
                    .modifier(TextRoleModifier(role: Tokens.Text.sectionLabel))
                    .foregroundStyle(world.resolve(S.sectionLabel.text!, area: world.palette.fg).color).ink()
                    .padding(EdgeInsets(top: 0, leading: S.sectionLabel.padding[3], bottom: S.sectionLabel.padding[2], trailing: S.sectionLabel.padding[1]))
                    .padding(.bottom, G.labelToFirst - G.rowToRow)
            }
            if let w = data.pinned {
                WorkView(work: w, shareSkin: skin(w.share.id), open: workOpen, onBack: toggleWork, onShare: { onOpen(w.share.id, w.id) })
            }
            ForEach(data.today) { r in
                RowView(row: r).popSource(r.id).opacity(skin(r.id)).pressTap { onOpen(r.id, HomeScreen.thingID(r.id)) }
                    .motionProbe((reports ? "rect:" : "blur:") + r.id)   // rows that follow a morph above them (work, groups)
                    .transition(.opacity.combined(with: .scale(scale: Tokens.Press.scale, anchor: .top)))
                    .modifier(Landing(id: HomeScreen.thingID(r.id), corners: RowView.plate(r.form).joined(r.join).corners ?? .square)).environment(\.placedArea, world.marks[r.area])
                    // §93: the hairline gap in a run, after the landing so its glow starts at the plate's edge
                    .padding(.top, r.join?.above == true ? RowJoin.gap - G.rowToRow : 0)
                    .id(HomeScreen.thingID(r.id))
            }
            ForEach(data.groups) { g in
                GroupView(group: g, open: groupsOpen.contains(g.id), onTitle: { toggle(g.id) }, onPiece: { onOpen($0, $0) }, popSource: popSource)
            }
            ForEach(data.picks) { r in
                RowView(row: r).popSource(r.id).opacity(skin(r.id)).pressTap { onOpen(r.id, HomeScreen.thingID(r.id)) }
                    .motionProbe((reports ? "rect:" : "blur:") + r.id)
                    .modifier(Landing(id: HomeScreen.thingID(r.id), corners: RowView.plate(r.form).joined(r.join).corners ?? .square)).environment(\.placedArea, world.marks[r.area])
                    // §93: the hairline gap in a run, after the landing so its glow starts at the plate's edge
                    .padding(.top, r.join?.above == true ? RowJoin.gap - G.rowToRow : 0)
                    .id(HomeScreen.thingID(r.id))
                    .transition(.opacity.combined(with: .scale(scale: Tokens.Press.scale, anchor: .top)))
            }
            if let w = data.waiting {
                GroupView(group: w, open: groupsOpen.contains(w.id), onTitle: { toggle(w.id) }, onPiece: { onOpen($0, $0) }, popSource: popSource)
            }
            if !data.ahead.isEmpty {
                label(String(localized: "section.ahead"), first: data.todayEmpty)
                // Önümüzde's day stacks open like the others (prototype stackHTML: data-act="stack").
                ForEach(data.ahead) { g in
                    GroupView(group: g, open: groupsOpen.contains(g.id), onTitle: { toggle(g.id) }, onPiece: { onOpen($0, $0) }, popSource: popSource)
                }
            }
            if let c = data.closedYesterday {
                Self.pastLine(c, in: world)
                    .opacity(pastLineHidden ? 0 : 1)   // §84.3: gives way to the bot's line
                    .animation(Anim.spring(Tokens.Motion.quick), value: pastLineHidden)
                    .allowsHitTesting(!pastLineHidden)
                    .accessibilityHidden(pastLineHidden)
                    .contentShape(Rectangle())
                    .popSource("past")   // the past grows out of this line
                    .pressTap(onPast)
            }
        }
        .padding(.horizontal, Tokens.Space.gutter)
    }

    static let endRoom = Tokens.Stage.endRoom

    /// The line that opens the past (also the source copy the past's plate carries as it leaves).
    static func pastLine(_ c: String, in world: World) -> some View {
        let S = Tokens.Surfaces.pastLine
        return Text(verbatim: c).modifier(TextRoleModifier(role: Tokens.Text.pastLine))
            .foregroundStyle(world.resolve(S.text!, area: world.palette.fg).color)
            .padding(.horizontal, S.padding[1])
            .frame(height: S.size[1].pt)
    }

    static func thingID(_ rowID: String) -> String { rowID.split(separator: ":").last.map(String.init) ?? rowID }

    /// A section label after today; `first` (today has no label) drops the gap above it, which the strip already gave.
    private func label(_ s: String, first: Bool = false) -> some View {
        let S = Tokens.Surfaces.self, G = Tokens.Gap.Today.self
        return Text(verbatim: s.uppercased(with: Words.textLocale))
            .modifier(TextRoleModifier(role: Tokens.Text.sectionLabel))
            .foregroundStyle(world.resolve(S.sectionLabel.text!, area: world.palette.fg).color).ink()
            .padding(EdgeInsets(top: first ? 0 : Tokens.Gap.Home.stripToToday, leading: S.sectionLabel.padding[3], bottom: S.sectionLabel.padding[2], trailing: S.sectionLabel.padding[1]))
            .padding(.bottom, G.labelToFirst - G.rowToRow)
    }
}

/// The home's view state shared by its copies (see HomeScreen.shared).
@MainActor @Observable
final class HomeShared {
    var openWork: Bool?
    var openGroups: Set<String>?
    var dayOpen: Bool?
    /// The sharp copy's scroll at rest; the blurred copy is drawn at it.
    var scrollY: CGFloat = 0
    /// Where the sharp copy's strip rests (cards): the overview's copy of the strip box is drawn there.
    var stripAt: Double?
}

/// A scroll offset kept outside observation (written every scroll frame without redrawing).
final class ScrollBox { var y: CGFloat = 0; var idle = true }

/// A minimum height that animates through layout (each frame lays the column out at the floor's current value, so
/// the scroll view's content size, and its clamp, follow the spring).
struct ColumnFloor: ViewModifier, @preconcurrency Animatable {
    var height: CGFloat
    var animatableData: CGFloat { get { height } set { height = newValue } }
    func body(content: Content) -> some View { content.frame(minHeight: height, alignment: .top) }
}

/// The scrolling home under the status bar: content margin = the window's top inset, a fade over that height, the
/// frame extended over the top safe area.
struct UnderStatusBar: ViewModifier {
    let enabled: Bool
    func body(content: Content) -> some View {
        // D64 #3: the column also runs on under the home indicator, so the bottom fade (homeFade, stops from the
        // frame's bottom) ends at the screen's bottom as the prototype's does at its frame's, not 34 pt higher at the
        // safe area's edge. The content keeps its place by a bottom margin (the end room still clears the bot).
        // Both edges are ignored last, after the top mask: a mask sized to the safe frame cut the column at its bottom.
        let column = content.contentMargins(.bottom, UnderStatusBar.bottomInset, for: .scrollContent)
        if enabled {
            let top = UnderStatusBar.topInset
            column
                .contentMargins(.top, top, for: .scrollContent)
                .mask(alignment: .top) {
                    VStack(spacing: 0) {
                        LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: top)
                        Color.black
                    }
                }
                .ignoresSafeArea(.container, edges: [.top, .bottom])
        } else {
            column.ignoresSafeArea(.container, edges: .bottom)
        }
    }

    @MainActor static var bottomInset: CGFloat {
        let w = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows).first { $0.isKeyWindow }
        return w?.safeAreaInsets.bottom ?? 0
    }

    /// The key window's top safe inset (the status bar and island), read from UIKit: inside a view that ignores the
    /// safe area SwiftUI reports 0.
    @MainActor static var topInset: CGFloat {
        let w = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows).first { $0.isKeyWindow }
        return w?.safeAreaInsets.top ?? 0
    }
}

/// The empty home (§66, T88 #7, T90; sketches/empty/index.html): when he holds nothing, the page is a clock; the bot
/// stays in its corner and the rest is the world's texture and light. One layout, "Başlığın yerinde" (batch 2.2):
/// one line in the date's slot and role ("<date> · Bugün açık."); the clock hangs from the sentence's cap line at
/// three times its size, weight 700, its ink on the gutter.
/// The time is live (HH:mm); its digits change without motion.
/// Feeling: a clear day, nothing waiting.
struct ClockPage: View {
    let data: HomeData
    let height: CGFloat
    @Environment(\.world) private var world

    var body: some View {
        TimelineView(.everyMinute) { tl in
            let t = Self.clock.string(from: tl.date)
            inPlace(t)
        }
        .accessibilityElement(children: .combine)
    }

    // The header's own slots.
    private func inPlace(_ t: String) -> some View {
        let T = Tokens.Text.self, S = Tokens.Surfaces.self
        let f = Self.clockFont(size: T.headerSentence.size * 3)
        let drop = Self.digitTop(f) - Self.capTop(T.headerSentence.uiFont)   // the clock's baseline below the sentence's
        return VStack(alignment: .leading, spacing: 0) {
            Color.clear.frame(height: HeaderView.topRoom(height))
            Text(verbatim: "\(data.date) · \(data.sentence)").modifier(TextRoleModifier(role: T.headerDate))
                .foregroundStyle(world.resolve(S.headerDate.text!, area: world.palette.fg).color)
                .lineLimit(1)
            ZStack(alignment: Alignment(horizontal: .leading, vertical: .firstTextBaseline)) {
                Text(verbatim: "B").modifier(TextRoleModifier(role: T.headerSentence)).hidden()
                clockText(t, f)
                    .alignmentGuide(.firstTextBaseline) { d in d[.firstTextBaseline] - drop }
            }
            .padding(.top, Tokens.Gap.Header.dateToSentence)
            WaitingWordsLine()   // §79, under the clock on the empty home
            AskNoticeLine()      // §91
        }
        .padding(.horizontal, Tokens.Space.gutter)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    /// The clock, its ink (not its box) on the gutter: the first digit's side bearing is taken back.
    private func clockText(_ t: String, _ f: UIFont) -> some View {
        Text(verbatim: t).font(Font(f)).tracking(NativeChoices.EmptyHome.clockTracking * f.pointSize)
            .foregroundStyle(world.resolve(Tokens.Surfaces.headerSentence.text!, area: world.palette.fg).color)
            .lineLimit(1).fixedSize()
            .offset(x: -Self.glyph("0", f).minX)
    }

    private static let clock: DateFormatter = { let f = DateFormatter(); f.dateFormat = "HH:mm"; return f }()

    /// The header's family (SF Pro Rounded) at weight 700 with tabular digits, so the minutes change in place.
    static func clockFont(size: CGFloat) -> UIFont {
        let ui = UIFont.systemFont(ofSize: size, weight: .bold)
        let d = (ui.fontDescriptor.withDesign(.rounded) ?? ui.fontDescriptor)
            .addingAttributes([.featureSettings: [[UIFontDescriptor.FeatureKey.type: kNumberSpacingType,
                                                   UIFontDescriptor.FeatureKey.selector: kMonospacedNumbersSelector]]])
        return UIFont(descriptor: d, size: size)
    }

    /// A glyph's ink box (baseline at y 0, up is +y).
    static func glyph(_ c: Character, _ f: UIFont) -> CGRect {
        let ct = f as CTFont
        var u = Array(String(c).utf16), g = [CGGlyph](repeating: 0, count: u.count)
        CTFontGetGlyphsForCharacters(ct, &u, &g, u.count)
        var r = CGRect.zero
        CTFontGetBoundingRectsForGlyphs(ct, .horizontal, &g, &r, 1)
        return r
    }
    static func digitTop(_ f: UIFont) -> CGFloat { glyph("0", f).maxY }
    static func capTop(_ f: UIFont) -> CGFloat { glyph("B", f).maxY }
}

extension HomeData {
    /// Nothing held: no thing on any part of the home (the clock page).
    var holdsNothing: Bool {
        dayEntries.isEmpty && deadlines.isEmpty && pinned == nil && today.isEmpty && groups.isEmpty && picks.isEmpty
            && waiting == nil && ahead.isEmpty
    }
}

private struct PastLineHiddenKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    /// §84.3: the bot's line shows at the bottom; the past line under the list gives way to it.
    var pastLineHidden: Bool { get { self[PastLineHiddenKey.self] } set { self[PastLineHiddenKey.self] = newValue } }
}
