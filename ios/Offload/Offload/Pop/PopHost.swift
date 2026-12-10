import SwiftUI
import OffloadCore
import OffloadKit

/// The coordinate space pops measure their sources in (the home's frame).
let popSpace = "popSpace"

/// Every tappable source on the home reports its frame (rows, the share, strip cards, pieces), so a pop can start
/// from wherever the thing was touched.
struct PopSourceKey: PreferenceKey {
    static let defaultValue: [String: CGRect] = [:]
    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) { value.merge(nextValue()) { $1 } }
}

extension View {
    func popSource(_ key: String) -> some View {
        background(GeometryReader { g in Color.clear.preference(key: PopSourceKey.self, value: [key: g.frame(in: .named(popSpace))]) })
    }
}

/// Where the pop card sits: lifted above its source, kept clear of the top and the bottom (Tokens.Motion.PopPlace).
enum PopMetrics {
    static let lift = Tokens.Motion.PopPlace.lift
    static let topMin = Tokens.Motion.PopPlace.topMin
    static let bottomRoom = Tokens.Motion.PopPlace.bottomRoom
}

/// One open pop: which source, which thing, and its progress p on the `pop` spring (design_spec §5.8).
@MainActor @Observable
final class PopController {
    private(set) var sourceKey: String?
    private(set) var thingID: String?
    /// The source's frame at the tap (re-measured at close, so the card lands on the row's new form).
    private(set) var from: CGRect = .zero
    /// The home's scroll when `from` was measured, and its live scroll (the sharp copy writes it every frame).
    private(set) var fromScroll: CGFloat = 0
    var scroll: CGFloat = 0
    /// `from` in scroll-content coordinates: where the source is now, after any scroll since it was measured (a
    /// column coming down clamps the scroll while the pop closes; the plate lands where the place is now).
    var at: CGRect { from.offsetBy(dx: 0, dy: fromScroll - scroll) }
    let p = SpringDriver(Tokens.Motion.pop, value: 0)
    /// The bot's own way to its slot and back, on `travel` (prototype botTo → travel): slower than the card.
    let bot = SpringDriver(Tokens.Motion.travel, value: 0)
    var sources: [String: CGRect] = [:]

    var isOpen: Bool { thingID != nil }

    /// No pop opens (the world picker is open: the home is a picture of the world).
    var locked = false

    func open(source: String, thing: String) {
        guard !locked else { return }
        sourceKey = source; thingID = thing
        from = sources[source] ?? .zero; fromScroll = scroll
        #if DEBUG
        // T80 #1 diagnosis: which thing a tap opened, and where its source sits.
        DevLog.shared.event("open-" + thing, ["x": from.minX, "y": from.minY, "w": from.width, "h": from.height, "scroll": scroll])
        #endif
        p.onFrame = nil; bot.onFrame = nil
        p.go(to: 1); bot.go(to: 1)
    }

    /// True: the next close lands where the pop was opened, not on the source's new frame (a thing that moves
    /// elsewhere is closed into its old place, where the bot picks it up).
    var keepSource = false

    /// Close on the same spring from wherever it is; the pop leaves when p reaches 0.
    func close() {
        if !keepSource, let k = sourceKey, let r = sources[k] { from = r; fromScroll = scroll }
        keepSource = false
        p.go(to: 0); bot.go(to: 0)
        // The pop leaves when both the card and the bot are back (the bot is home before the resting one shows).
        let done: (Double) -> Void = { [weak self] _ in
            guard let self, self.p.target == 0, self.bot.target == 0, self.p.value <= 0.001, self.bot.value <= 0.001 else { return }
            self.sourceKey = nil; self.thingID = nil; self.p.onFrame = nil; self.bot.onFrame = nil
        }
        p.onFrame = done; bot.onFrame = done
    }

    /// The Gallery's still pops: open at rest, no motion.
    func pin(source: String, thing: String) {
        sourceKey = source; thingID = thing; from = sources[source] ?? .zero; fromScroll = scroll
        p.hold(at: 1); bot.hold(at: 1)
    }
}

/// One menu part: an outcome to send through the Session, or a sub-menu.
struct MenuItem: Identifiable {
    let id = UUID()
    let label: String
    var action: Action? = nil
    var sub: [MenuItem] = []
    /// A choice that is not a core outcome (the stage's answers): run instead of `choose`.
    var tap: (() -> Void)? = nil
}

/// What the pop says about its thing.
struct PopContent {
    let head: RowModel
    let sentence: String
    let ask: String?
    var menu: [MenuItem]
    /// The work's band inside the head when the source is a share (segments and the line under them).
    var band: PinnedWork? = nil
    /// A sub-menu path to open at rest (Gallery stills), by label.
    var openPath: [String] = []
    /// How the source is drawn where it was touched: the plate the pop's plate morphs from (design_spec §5.8).
    var sourceSurface: Surface = Tokens.Surfaces.row
    var sourceArea: Tokens.AreaKey = .okul
    /// A strip card's own content (it differs from the head): it fades out as the head's content fades in. Nil when
    /// the source shows the head itself (a row, a share): then the content is one element that travels with the plate.
    var sourceCard: StripItem? = nil
    /// A group piece's own content (mark and name in the piece's form, not the head's): it fades out in the flight's
    /// first third as the head's content fades in in its last (Morph.fadeOut / fadeIn), on the one plate.
    var sourcePiece: (item: (id: String, area: Tokens.AreaKey, title: String), square: Bool)? = nil

    /// The card's plate: the head's row form, or the pop card with the work's band.
    var cardSurface: Surface { band == nil ? RowView.plate(head.form) : Tokens.Surfaces.popCard }
}

/// The pop layer: scrim over the (blurred) home, the plate carrying the thing from its source to the card, the bot
/// slot and sentence, the menu and "ya da söyle". Everything reads one progress p (Tokens.Motion.Pop ramps).
struct PopLayer: View {
    @Environment(\.world) private var world
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let pop: PopController
    let content: PopContent?
    let size: CGSize
    var choose: (Action?) -> Void = { _ in }
    @State private var columnHeight: CGFloat = 0
    /// The shared parts' places in the source's content ("src:title") and in the head ("dst:title"), each in its own
    /// container's space (D59 #14).
    @State private var partsAt: [String: CGRect] = [:]
    /// D59 #20: the bot has reached its slot: its sentence comes, then the options one by one.
    @State private var arrived = false
    /// The bot's travel progress at which it counts as arrived (D59 #20, native choice, NativeChoices: the prototype's botTo resolves the talk on the
    /// flight's end; 0.92 of `travel` is where it visibly sits in the slot).
    static let arriveAt = NativeChoices.popArriveAt
    /// The options start this long after the sentence (native choice, NativeChoices; D59 #20 "then the options below it").
    static let menuAfterSay = NativeChoices.popMenuAfterSay

    var body: some View {
        // Reduce Motion (access A7): nothing travels; the card, its sentence and the bot are drawn in their places and
        // the whole pop fades on the same spring.
        let p0 = pop.p.value, p = reduceMotion ? 1 : p0, R = Tokens.Motion.Pop.self
        ZStack(alignment: .topLeading) {
            // The scrim is in the hierarchy from the first frame at opacity p (never inserted late).
            world.resolve(Tokens.Surfaces.scrim.ground!, area: world.palette.fg).color
                .opacity(reduceMotion ? 1 : p)
                .contentShape(Rectangle())
                .onTapGesture { pop.close() }
                .allowsHitTesting(pop.isOpen)
                .accessibilityHidden(true)   // access A5: a tap-to-close surface, not an element (VoiceOver closes with escape)
                // Edge to edge (D64 #2): every full-screen layer covers the status bar and the home indicator, as the stage's
                // veil does; only the content keeps to the safe area.
                .ignoresSafeArea()
            if let c = content, pop.isOpen {
                let card = target(c)
                // One plate carries the thing from its source to the card: frame, corners, ground and shadow on p.
                let plate = MorphPlate(from: MorphLook(rect: pop.at, surface: c.sourceSurface, area: world.marks[c.sourceArea]),
                                       to: MorphLook(rect: card, surface: c.cardSurface, area: world.marks[c.head.area]),
                                       progress: p, probe: ".o-pop-plate")
                let r = plate.rect, corners = plate.corners   // not .surface: that reads the world from outside a body (SwiftUI warns every frame)
                plate
                // The content rides the plate's origin, clipped to its shape (never past its corners), each laid out at
                // its own end's size (core.js apply: the clone at the source's, the card's content at the card's).
                let carried = c.sourceCard != nil || c.sourcePiece != nil
                let shared = carried ? PopParts.shared(partsAt) : []
                ZStack(alignment: .topLeading) {
                    if let item = c.sourceCard {
                        StripCard(item: item, width: pop.at.width, plated: false)
                            .coordinateSpace(.named(PopPartKey.space))
                            .environment(\.popParts, PopParts(side: "src", shared: shared))
                            .offset(x: r.minX, y: r.minY)
                            .opacity(1 - R.ramp(p, R.cloneFade))
                    }
                    if let piece = c.sourcePiece {
                        GroupPieces.content(piece.item, square: piece.square, in: world)
                            .frame(width: pop.at.width, height: pop.at.height)
                            .coordinateSpace(.named(PopPartKey.space))
                            .environment(\.popParts, PopParts(side: "src", shared: shared))
                            .offset(x: r.minX, y: r.minY)
                            .opacity(Morph.fadeOut(p))
                    }
                    if !Self.skips("head") { PopHead(content: c, plated: false, bodyOpacity: R.ramp(p, R.cardContentIn))
                        .frame(width: card.width, height: card.height)
                        .coordinateSpace(.named(PopPartKey.space))
                        .environment(\.popParts, carried ? PopParts(side: "dst", shared: shared) : nil)
                        .offset(x: r.minX, y: r.minY)
                        .opacity(headOpacity(c, p)) }
                    // The parts the source and the head share (title, hour, leaf; a piece's mark and title) are one
                    // element each: drawn once in the head's style, moving from the source's place to the head's on
                    // the plate's p, scaled by width (D59 #14: nothing fades out for a copy to fade in).
                    ForEach(shared.sorted(), id: \.self) { k in
                        if let a = partsAt["src:" + k], let b = partsAt["dst:" + k], b.width > 0 {
                            // Texts keep their size (the same type on both sides; a card's title may wrap where the
                            // head's does not) and move by their top-left; a leaf or mark scales by width about its
                            // centre line.
                            let text = k == "title" || k == "hour" || k == "area", leaf = k == "leaf"
                            // A leaf changes form with its size (LeafView.form): drawn at its own size, never scaled.
                            let k0 = text || leaf ? 1 : Morph.lerp(a.width, b.width, p) / b.width
                            let x = Morph.lerp(a.minX, b.minX, p)
                            let h = leaf ? Morph.lerp(a.height, b.height, p) : b.height * k0
                            let y = text ? Morph.lerp(a.minY, b.minY, p) : Morph.lerp(a.midY, b.midY, p) - h / 2
                            let w = Morph.lerp(a.width, b.width, p), L = Tokens.Leaf.self
                            let form = leaf ? Double((w - L.smallSize.width) / (L.size.width - L.smallSize.width)) : nil
                            RowView.sharedPart(k, c.head, leafForm: form, in: world)
                                .fixedSize()
                                .frame(width: b.width, height: b.height, alignment: .topLeading)
                                .scaleEffect(k0, anchor: .topLeading)
                                .offset(x: r.minX + x, y: r.minY + y)
                        }
                    }
                }
                .onPreferenceChange(PopPartKey.self) { v in MainActor.assumeIsolated { if v != partsAt { partsAt = v } } }
                .frame(width: size.width, height: size.height, alignment: .topLeading)
                .mask(alignment: .topLeading) {
                    corners.shape.frame(width: max(0, r.width), height: max(0, r.height)).offset(x: r.minX, y: r.minY)
                }
                .allowsHitTesting(false)
                // D81 A: the card and the talk keep the touches that land on them (prototype_v13.html:3905: only a tap
                // outside .o-pop-card and .o-pop-talk closes the pop): a tap or a short drag there does nothing, where
                // the scrim behind took it as a tap and closed the pop under the finger.
                Color.clear.contentShape(corners.shape)
                    .frame(width: max(0, r.width), height: max(0, r.height))
                    .offset(x: r.minX, y: r.minY)
                    .onTapGesture {}
                    .accessibilityHidden(true)
                if !Self.skips("talk") { talk(c)
                    .background(Color.clear.contentShape(Rectangle()).onTapGesture {})
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("pop.talk")   // UI tests: a pop is open
                    .frame(width: size.width - 2 * Tokens.Space.gutter, alignment: .leading)
                    .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { columnHeight = $0 }
                    // y follows the plate's travel (core.js: the talk moves by the plate's offset from the card).
                    .offset(x: Tokens.Space.gutter, y: card.maxY + Tokens.Gap.Pop.cardToTalk + (r.minY - card.minY))
                    .opacity(R.ramp(p, R.talkIn))
                    .allowsHitTesting(p > 0.5 && arrived) }
                // Above everything in the pop (the card, the sentence, the options), at rest and in flight.
                if !Self.skips("bot") { travellingBot(card: card, p: reduceMotion ? 1 : pop.bot.value) }
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .opacity(reduceMotion ? p0 : 1)
        .onChange(of: p0) { MotionProbe.shared.log(".o-scrim", CGRect(x: p0, y: 0, width: 0, height: 0)) }
        .onChange(of: pop.bot.value) { _, v in
            if pop.bot.target == 1, v >= Self.arriveAt, !arrived { arrived = true }
        }
        .onChange(of: pop.thingID) { arrived = false }
        // VoiceOver's escape (two-finger Z) closes the pop, as it closes the sheets (batch 2.5).
        .accessibilityAction(.escape) { if pop.isOpen { pop.close() } }
    }

    /// The head's content: one element with the source when the source shows the head itself (a row, a share); after
    /// a strip card's content (the pop's card ramp) or a piece's (the engine's last third).
    private func headOpacity(_ c: PopContent, _ p: Double) -> Double {
        let o = c.sourceCard != nil ? Tokens.Motion.Pop.ramp(p, Tokens.Motion.Pop.cardContentIn) : c.sourcePiece != nil ? Morph.fadeIn(p) : 1
        MotionProbe.shared.log(".o-pop-card-content", CGRect(x: p, y: 0, width: 0, height: 0), opacity: o)
        if c.sourceCard != nil || c.sourcePiece != nil {
            MotionProbe.shared.log(".o-pop-clone", CGRect(x: p, y: 0, width: 0, height: 0),
                                   opacity: c.sourcePiece != nil ? Morph.fadeOut(p) : 1 - Tokens.Motion.Pop.ramp(p, Tokens.Motion.Pop.cloneFade))
        }
        return o
    }

    /// The resting bot travels to its slot beside the sentence as the pop opens (and back as it closes), on its own
    /// `travel` spring (PopController.bot): first left along the bottom, below the menu, then up the text-free column left of the marks
    /// (design_spec §5.11 path rule). Still while it moves (TEMP: the rig over the blur doubled the frame time on the
    /// simulator; measure on the phone).
    @ViewBuilder private func travellingBot(card: CGRect, p: Double) -> some View {
        let S = Tokens.Surfaces.self, d = BotView.diameter, rest = BotView.rest(in: size)
        let slot = CGPoint(x: Tokens.Space.gutter + (S.popBotslot.origin?.x ?? 0) + BotView.slot / 2,
                           y: card.maxY + Tokens.Gap.Pop.cardToTalk + (S.popBotslot.origin?.y ?? 0) + BotView.slot / 2)
        let R = Tokens.Motion.Pop.self
        let px = R.ramp(p, 0...0.6), py = R.ramp(p, 0.4...1)
        let k = 1 + (BotView.slot / d - 1) * p
        BotView(mood: .attend)
            .transformEnvironment(\.botStill) { $0 = $0 || !Self.liveBot }   // keeps a still parent (Gallery, -botStill)
            .scaleEffect(k)
            .position(x: rest.x + (slot.x - rest.x) * px, y: rest.y + (slot.y - rest.y) * py)
            .allowsHitTesting(false)
    }

    /// ROUTE 1.3b (Debug): `-popSkip head,talk,bot,hide` leaves parts of the pop out of a perf run, to find what the
    /// open's one slow frame builds. Release skips nothing.
    static func skips(_ part: String) -> Bool { skipped.contains(part) }
    private static let skipped: Set<String> = {
        #if DEBUG
        return Set((UserDefaults.standard.string(forKey: "popSkip") ?? "").split(separator: ",").map(String.init))
        #else
        return []
        #endif
    }()

    /// TEMP: the pop's bot is held still (a live rig over the blur doubled the frame time on the simulator);
    /// `-popBotLive` runs it live, to measure the cost on the phone.
    static let liveBot = ProcessInfo.processInfo.arguments.contains("-popBotLive")

    /// The card: full width at the gutters, at the source's y lifted, moved up only as far as the column needs.
    private func target(_ c: PopContent) -> CGRect {
        let w = size.width - 2 * Tokens.Space.gutter
        // The head keeps its row form's height (a strip card grows into its thing's row).
        let h = (c.head.form == .done || c.head.form == .dropped ? Tokens.Surfaces.done : Tokens.Surfaces.row).size[1].pt
            + (c.band == nil ? 0 : PopHead.bandHeight)
        let bottom = size.height - PopMetrics.bottomRoom
        let y = min(pop.from.minY - PopMetrics.lift, bottom - h - Tokens.Gap.Pop.cardToTalk - columnHeight)
        return CGRect(x: Tokens.Space.gutter, y: max(PopMetrics.topMin, y), width: w, height: h)
    }

    private func talk(_ c: PopContent) -> some View {
        let S = Tokens.Surfaces.self, T = Tokens.Text.self
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: Tokens.Gap.Pop.botSlotToBody) {
                // The slot keeps its room; the bot itself travels in (travellingBot), drawn above the column.
                Color.clear
                    .frame(width: BotView.slot, height: BotView.slot)
                    .offset(x: S.popBotslot.origin?.x ?? 0, y: S.popBotslot.origin?.y ?? 0)
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: c.sentence).modifier(TextRoleModifier(role: T.popSay))
                        .opacity(arrived ? 1 : 0)
                        .animation(Anim.spring(Tokens.Motion.quick), value: arrived)
                        .foregroundStyle(world.resolve(S.popSay.text!, area: world.palette.fg).color)
                    if let ask = c.ask {
                        Text(verbatim: ask).modifier(TextRoleModifier(role: T.popSayAsk))
                            .foregroundStyle(world.resolve(S.popAsk.text!, area: world.palette.fg).color)
                            .opacity(arrived ? 1 : 0)
                            .animation(Anim.spring(Tokens.Motion.quick), value: arrived)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.trailing, S.popTalk.padding[1])
            if !c.menu.isEmpty {
                MenuView(items: c.menu, initialPath: c.openPath, shown: arrived, shownAfter: Self.menuAfterSay) { choose($0) }
                    .padding(.top, Tokens.Gap.Pop.sayToMenu)
                Text(String(localized: "pop.orSay")).modifier(TextRoleModifier(role: T.menuOr))
                    .foregroundStyle(world.resolve(S.menuOr.text!, area: world.palette.fg).color)
                    .opacity(arrived ? 1 : 0)
                    .animation(Anim.spring(Tokens.Motion.quick, delay: Self.menuAfterSay + Tokens.Motion.MenuStep.delay(c.menu.count)), value: arrived)
                    .frame(minHeight: S.menuOr.size[2].pt)   // its 40 pt box, text centred in it
                    .padding(.leading, S.popTalk.padding[3])
                    .padding(.top, Tokens.Gap.Menu.menuToOr)
            }
        }
    }
}

/// The menu: one cream bubble, parts 48 tall joined by 3 pt, outer corners 22, inner joins 5, text at x 44.
/// A part with a sub-menu becomes a quiet head (40 tall, Surfaces.menuHead; tap = back) and its options grow
/// beneath on the `menu` spring, each fading in at 20 + 26 i ms.
struct MenuView: View {
    @Environment(\.world) private var world
    let items: [MenuItem]
    var initialPath: [String] = []
    /// The parts' text inset: the pop's (past the bot) by default; the stage's menu starts at the lyric x.
    var textInset: CGFloat = Tokens.Surfaces.popTalk.padding[3]
    /// False keeps the parts' room but unseen; true brings them in one by one (MenuStep.delay(i), after `shownAfter`).
    var shown = true
    var shownAfter: Double = 0
    let choose: (Action?) -> Void
    @State private var path: [Int] = []
    @State private var appeared = false

    private var level: (head: String?, parts: [MenuItem]) {
        var parts = items, head: String? = nil
        for i in path where i < parts.count { head = parts[i].label; parts = parts[i].sub }
        return (head, parts)
    }

    var body: some View {
        let S = Tokens.Surfaces.self, R = Tokens.Radius.self, l = level
        VStack(spacing: Tokens.Gap.Menu.partToPart) {
            if let head = l.head {
                Button { withAnimation(Anim.spring(Tokens.Motion.menu)) { _ = path.popLast() } } label: {
                    Text(verbatim: head).modifier(TextRoleModifier(role: Tokens.Text.menuHead))
                        .foregroundStyle(world.resolve(S.menuHead.text!, area: world.palette.fg).color)
                        .padding(.leading, S.menuHead.padding[3])
                        .frame(maxWidth: .infinity, minHeight: S.menuHead.size[2].pt, alignment: .leading)
                        .background(Plate(surface: S.menuHead))
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .transition(.opacity)
            }
            ForEach(Array(l.parts.enumerated()), id: \.element.id) { i, item in
                let first = i == 0 && l.head == nil, last = i == l.parts.count - 1
                let surface = Surface(ground: S.menuPart.ground, fills: S.menuPart.fills, shadows: S.menuPart.shadows,
                                      corners: Corners(first ? R.menu : R.join, first ? R.menu : R.join, last ? R.menu : R.join, last ? R.menu : R.join))
                Button {
                    if !item.sub.isEmpty { withAnimation(Anim.spring(Tokens.Motion.menu)) { path.append(i) } }
                    else if let tap = item.tap { tap() } else { choose(item.action) }
                } label: {
                    Text(verbatim: item.label).modifier(TextRoleModifier(role: Tokens.Text.menuPart))
                        .foregroundStyle(world.resolve(S.menuPart.text ?? .fixed(world.palette.ink), area: world.palette.fg).color)
                        .padding(.leading, textInset)
                        .frame(maxWidth: .infinity, minHeight: Tokens.Hit.menuPart, alignment: .leading)
                        .background(Plate(surface: surface))
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .opacity(shown ? 1 : 0)
                .animation(Anim.spring(Tokens.Motion.quick, delay: shown ? shownAfter + Tokens.Motion.MenuStep.delay(i) : 0), value: shown)
                .transition(.asymmetric(
                    insertion: .opacity.animation(Anim.spring(Tokens.Motion.quick, delay: Tokens.Motion.MenuStep.delay(i))),
                    removal: .opacity.animation(Anim.spring(Tokens.Motion.quick))))
            }
        }
        .cssFilters(S.menu.filters)
        .onAppear {
            guard !appeared else { return }
            appeared = true
            var parts = items
            for label in initialPath {
                guard let i = parts.firstIndex(where: { $0.label == label }) else { break }
                path.append(i); parts = parts[i].sub
            }
        }
    }
}

/// The pop's head: the row itself; a share also carries its work's band and line (design_spec §5.8).
struct PopHead: View {
    @Environment(\.world) private var world
    let content: PopContent
    /// False when the pop's morph plate draws the ground (the head is then only its content).
    var plated = true
    /// The band block under the head (days and the "… saati bitti · bugün · teslim" line): it has no place in the
    /// source row, so it fades on the pop's card-content ramp instead of being cut by the shrinking plate (D59 #13).
    var bodyOpacity = 1.0
    /// The band block's height: segments, the line under them, the band's bottom padding.
    static var bandHeight: CGFloat {
        Tokens.Surfaces.workDays.size[1].pt + Tokens.Gap.Work.titleToDays + Tokens.Text.rowMeta.lineHeight! + Tokens.Surfaces.popBand.padding[2]
    }

    var body: some View {
        let S = Tokens.Surfaces.self, a = world.marks[content.head.area]
        if let w = content.band {
            VStack(alignment: .leading, spacing: 0) {
                RowView(row: content.head, plated: false).frame(height: S.row.size[1].pt)
                VStack(alignment: .leading, spacing: Tokens.Gap.Work.titleToDays) {
                    WorkBand(work: w).frame(height: S.workDays.size[1].pt)
                    HStack(spacing: 0) {
                        Text(String(localized: "band.done \(Words.amount(w.doneAmount, w.unit))")).foregroundStyle(world.resolve(S.popBandLine.text!, area: a).color)
                        Spacer(minLength: 0)
                        Text(String(localized: "band.today")).foregroundStyle(world.resolve(S.popBandToday.text!, area: a).color)
                        Spacer(minLength: 0)
                        Text(verbatim: w.dueLine).foregroundStyle(world.resolve(S.popBandLine.text!, area: a).color)
                    }
                    .modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                    .accessibilityElement(children: .combine)   // access A4: one line read once, not three small targets
                }
                .padding(EdgeInsets(top: 0, leading: S.popBand.padding[3], bottom: S.popBand.padding[2], trailing: S.popBand.padding[1]))
                .opacity(bodyOpacity)
            }
            .background(Plate(surface: S.popCard, area: a).opacity(plated ? 1 : 0))
        } else {
            RowView(row: content.head, plated: plated)
        }
    }
}

/// Every tappable presses to Tokens.Press.scale on the `press` spring.
struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? Tokens.Press.scale : 1)
            .animation(Anim.spring(Tokens.Motion.press), value: configuration.isPressed)
            // 4.3: the touch-down haptic every press has (selection has no sound, so minRepeat does not hold back
            // the outcome's tick that follows).
            .onChange(of: configuration.isPressed) { _, down in if down { Feedback.shared.play(.selection) } }
    }
}

/// The common press for a system button (a ShareLink): the squash and the touch-down haptic (batch 4.1).
struct PressButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { PressStyle().makeBody(configuration: configuration) }
}

/// D59 #14: the parts a pop's source and head share move as one element. Inside a pop, a tagged part (`popPart`) of
/// the source's content ("src") or of the head ("dst") reports its place and, once both sides have it, hides: the
/// pop draws it once, moving between the two places.
struct PopParts: Equatable {
    let side: String
    let shared: Set<String>
    static func shared(_ at: [String: CGRect]) -> Set<String> {
        Set(at.keys.filter { $0.hasPrefix("src:") }.map { String($0.dropFirst(4)) }.filter { at["dst:" + $0] != nil })
    }
}

struct PopPartKey: PreferenceKey {
    static let space = "popPart"
    static let defaultValue: [String: CGRect] = [:]
    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) { value.merge(nextValue()) { $1 } }
}

private struct PopPartsEnvKey: EnvironmentKey { static let defaultValue: PopParts? = nil }
extension EnvironmentValues {
    var popParts: PopParts? { get { self[PopPartsEnvKey.self] } set { self[PopPartsEnvKey.self] = newValue } }
}

private struct PopPartTag: ViewModifier {
    let key: String
    @Environment(\.popParts) private var parts
    func body(content: Content) -> some View {
        if let parts {
            content
                .opacity(parts.shared.contains(key) ? 0 : 1)
                .background(GeometryReader { g in
                    Color.clear.preference(key: PopPartKey.self, value: [parts.side + ":" + key: g.frame(in: .named(PopPartKey.space))])
                })
        } else {
            content
        }
    }
}

extension View {
    /// A part a pop may carry from its source to its head as one element (no-op outside a pop).
    func popPart(_ key: String) -> some View { modifier(PopPartTag(key: key)) }
}
