import SwiftUI
import OffloadCore
import OffloadKit

extension PopContent {
    /// The pop of one thing, from the core: the head is the source's own row form (the row, the share, or a strip
    /// card's thing as a row), the sentence its note and facts, the choices what the core allows for its state.
    @MainActor init?(source: String, thingID: String, data: HomeData, state: OffloadState, now: Now, workOpen: Bool = false) {
        guard let t = state.things.first(where: { $0.id.rawValue == thingID }) else { return nil }
        let rows = data.today + data.picks + (data.pinned.map { [$0.share] } ?? [])
        let row = rows.first { $0.id == source } ?? HomeData.row(t, now: now)
        // In the pop the head is always a solid plate (Surfaces.popHead): a quiet row comes forward as an open
        // plate that keeps its quiet mark.
        head = row.form == .quiet
            ? RowModel(id: row.id, area: row.area, title: row.title, facts: row.facts, form: .open, hour: row.hour,
                       leaf: row.leaf, note: row.note, mark: .undated)
            : row
        // The kit's sentence parts: the facts once (dim), then one request drawn strong.
        let parts = Home.sentence(t, in: state, now: now)
        sentence = parts.filter { $0.role == .fact }.map { Words.say($0.say, now: now) }.joined(separator: " ")
        ask = parts.first { $0.role == .request }.map { Words.say($0.say, now: now) }
        func item(_ c: Home.Choice) -> MenuItem { MenuItem(label: Words.choice(c.kind), action: c.action, sub: c.next.map(item)) }
        menu = Home.choices(t, now: now).map(item)
        band = source.hasPrefix("share:") && data.pinned?.id == thingID ? data.pinned : nil
        // Where the plate starts: the source as it is drawn on the home (design_spec §5.8 "frame, corners and ground
        // from the source").
        sourceArea = row.area
        if source.hasPrefix("dl:"), let it = data.deadlines.first(where: { "dl:" + $0.id == source }) {
            sourceSurface = Tokens.Surfaces.stripCard; sourceArea = it.area; sourceCard = it
        } else if rows.contains(where: { $0.id == source }) {
            sourceSurface = (source.hasPrefix("share:") && workOpen ? Tokens.Surfaces.shareAttached : RowView.plate(row.form)).joined(row.join)
        } else if let g = (data.groups + (data.waiting.map { [$0] } ?? []) + data.ahead).first(where: { $0.items.contains { $0.id == source } }) {
            let square = GroupPieces.isSquare(GroupPieces.layout(g.items, width: 0, joins: g.joins).first { $0.contains { $0.id == source } } ?? [], of: g.items.count, joins: g.joins)
            sourceSurface = (square ? Tokens.Surfaces.pieceSquare : Tokens.Surfaces.piece).joined(g.joins[source])
            if let it = g.items.first(where: { $0.id == source }) { sourcePiece = (it, square) }
        }
    }
}

/// The home with its pop: the sharp home, a blurred copy that is always in the hierarchy at opacity p (blur present
/// from the first visible frame, never inserted on demand), and the pop layer above both.
struct HomeWithPop: View {
    @Environment(\.accessibilityReduceTransparency) private var systemReduceTransparency
    private var reduceTransparency: Bool { systemReduceTransparency || A11y.forceReduceTransparency }
    @Environment(\.world) private var world
    let data: HomeData
    let state: OffloadState
    let height: CGFloat
    var stripPosition: Double = 0
    var fixedScroll: CGFloat? = nil
    var openWork = false
    var openGroups: Set<String> = []
    var dayOpen = false
    /// The Gallery's overview state (states.json pop "due").
    var showOverview = false
    /// Debug motion runs: opens (true) or closes (false) the overview from outside, on its spring.
    var overviewCommand: Bool? = nil
    var showPast = false
    /// A still pop for the Gallery: (source key, thing id), opened at rest.
    var pinned: (source: String, thing: String)? = nil
    /// An outcome chosen in the menu: applied through the core by the owner, then the pop closes.
    var choose: (ThingID, Action) -> Void = { _, _ in }
    /// An owner-held controller (motion runs drive it); otherwise the view keeps its own.
    var controller: PopController? = nil
    /// The resting bot: tap opens the stage, long press Settings (the app passes them; the Gallery does not).
    var onBot: (() -> Void)? = nil
    var onBotLong: (() -> Void)? = nil
    /// False while the bot is away on the stage (or flying there): the home draws no resting bot.
    var restingBot = true
    /// The world picker (§66): while its gesture runs, the home is still copies in fixed worlds (see WorldPickerState).
    var picker: WorldPickerState? = nil
    @State private var own = PopController()
    @State private var shared = HomeShared()
    @State private var overview = false
    @State private var past = false
    /// The overview's (or the past's) progress on `pop`, both ways (design_spec §5.9).
    @State private var ownSheet = SpringDriver(Tokens.Motion.pop, value: 0)
    /// An owner-held sheet driver (motion runs wait for it to rest); otherwise the view keeps its own.
    var sheetDriver: SpringDriver? = nil
    private var sheet: SpringDriver { sheetDriver ?? ownSheet }
    private var pop: PopController { controller ?? own }

    var body: some View {
        let layers = picker?.layers ?? [], still = layers.first
        GeometryReader { geo in
            // Only the small fades read p each frame; the two home copies change only when a pop opens or closes
            // (step 9: reading p here rebuilt both copies every frame: p50 49 ms on the simulator).
            // The home copies never change for a pop: the plate covers the source, and the resting bot is drawn here.
            ZStack(alignment: .topLeading) {
                PFade(pop: pop, rising: false) {
                    // The sharp home gives way to the sheet's blurred copy on the sheet's own p (never at once).
                    DriverFade(driver: sheet, rising: false) {
                        home(skin: 1, bot: restingBot && !pop.isOpen ? 1 : 0, sharp: true).transformEnvironment(\.botStill) { $0 = $0 || pop.isOpen || overview || past }   // keeps a still parent (Gallery, -botStill)
                            .transformEnvironment(\.world) { if let still { $0 = still } }
                    }
                }
                // The picker's other worlds, each a still copy over the home; only their opacities move.
                if let picker, layers.count > 1 {
                    ForEach(1..<layers.count, id: \.self) { i in
                        home(skin: 1, bot: 0).environment(\.world, layers[i])
                            .modifier(StillFade(picker: picker, i: i))
                            .allowsHitTesting(false).accessibilityHidden(true)
                    }
                }
                if Self.copy != "none" {
                    PFade(pop: pop, rising: true) { blurredCopy(still) }
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)   // a picture of the home, not a second home for VoiceOver
                }
                if overview || past {
                    // Over the blurred home (its copy present from the first frame at opacity p); a tap outside closes.
                    DriverFade(driver: sheet, rising: true) {
                        ZStack {
                            Group { if reduceTransparency { OpaqueVeil() } else { home(skin: 1, bot: 0).blur(radius: Tokens.Blur.scrim) } }   // 5.2
                                .allowsHitTesting(false).accessibilityHidden(true)
                            world.resolve(Tokens.Surfaces.scrim.ground!, area: world.palette.fg).color
                                .ignoresSafeArea()   // edge to edge, as the pop's scrim and the stage's veil (D64 #2)
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture(perform: closeSheet)
                    // The card grows out of the strip's plate (or the past line) and returns into it on `pop`
                    // (design_spec §5.9; core.js openDue → popDrive from dl:box).
                    SheetLayer(sheet: sheet, pop: pop, source: past ? "past" : "dl:box", past: past, size: geo.size, clone: { w in
                        if past { if let c = data.closedYesterday { HomeScreen.pastLine(c, in: world) } }
                        else {
                            StripView(items: data.deadlines, barDays: data.barDays, today: data.now.day,
                                      position: shared.stripAt ?? stripPosition, cloneWidth: w)
                        }
                    }) {
                        if past { PastView(state: state, today: data.now.day, onClose: closeSheet, plated: false, onCard: $0) }
                        else { OverviewView(items: data.deadlines, today: data.now.day, onClose: closeSheet, plated: false, onCard: $0,
                                            onOpen: openFromOverview) }
                    }
                }
                PopLayer(pop: pop, content: content, size: geo.size) { action in
                    if let action, let id = pop.thingID {
                        choose(ThingID(id), action)
                        Feedback.shared.play(HomeWithPop.contact(action))
                    }
                    pop.close()
                }
            }
        }
        .onChange(of: overviewCommand) { _, v in if let v { if v { openSheet(past: false) } else { closeSheet() } } }
        .onAppear {
            if showOverview { overview = true; sheet.hold(at: 1) }
            if showPast { past = true; sheet.hold(at: 1) }
        }
    }

    private func openSheet(past isPast: Bool) {
        sheet.onFrame = nil
        if isPast { past = true } else { overview = true }
        sheet.go(to: 1)
    }

    /// Back into its source on the same spring, from wherever it is; the sheet leaves when it is home.
    /// Batch 2.1: a row in "Teslimler" closes the sheet and opens its thing's pop. The pop grows from the strip's card
    /// when its frame is known (the card the sheet came from); otherwise from the row itself, never from the corner.
    private func openFromOverview(_ id: String, _ row: CGRect) {
        closeSheet()
        let source = "dl:" + id
        if pop.sources[source] == nil, row != .zero { pop.sources["ov:" + id] = row }
        pop.open(source: pop.sources[source] != nil ? source : "ov:" + id, thing: id)
    }

    private func closeSheet() {
        sheet.go(to: 0)
        sheet.onFrame = { [sheet] v in
            guard sheet.target == 0, v <= 0.001 else { return }
            MainActor.assumeIsolated { overview = false; past = false; sheet.onFrame = nil }
        }
    }

    /// The blurred copy under a pop, flattened into one layer before its blur (ROUTE 1.3): its opacity changes every
    /// frame of an open or close, and on a tree of many layers that was costly (device 2026-12-06: with the copy, closes
    /// ran at 20-25 ms a frame; without it, at 8.3). Flattened first, the copy is drawn once per open or close and the
    /// blur works on one texture. Flattening before the blur keeps the blur itself unchanged (simulator screenshots
    /// match within the run-to-run noise; flattening after it brightened the blurred marks).
    /// No bot under the blur: its own blur filter made every frame cost ~45 ms.
    @ViewBuilder private func blurredCopy(_ still: World?) -> some View {
        if reduceTransparency { OpaqueVeil().transformEnvironment(\.world) { if let still { $0 = still } } } else {   // 5.2
        switch Self.copy {
        case "blur", "plain":
            home(skin: 1, bot: 0).blur(radius: Self.copy == "plain" ? 0 : Tokens.Blur.scrim)
                .transformEnvironment(\.world) { if let still { $0 = still } }
        case "flatpost":
            home(skin: 1, bot: 0).blur(radius: Tokens.Blur.scrim).drawingGroup()
                .transformEnvironment(\.world) { if let still { $0 = still } }
        default:
            home(skin: 1, bot: 0).drawingGroup().blur(radius: Tokens.Blur.scrim)
                .transformEnvironment(\.world) { if let still { $0 = still } }
        }
        }
    }

    /// ROUTE 1.3 (Debug): `-popCopy flat|flatpost|blur|plain|none`: the copy flattened then blurred (the app), blurred
    /// then flattened, blurred as a live tree (before the fix), sharp, or not drawn. Release always draws it flat.
    static let copy: String = {
        #if DEBUG
        return UserDefaults.standard.string(forKey: "popCopy") ?? "flat"
        #else
        return "flat"
        #endif
    }()

    /// Gallery only: opens a sub-menu path on the kit's menu.
    var menuOverride: ((PopContent) -> PopContent)? = nil

    /// The contact moment of an outcome (design_spec §8).
    static func contact(_ a: Action) -> Contact {
        switch a {
        case .close, .closePart: return .tick
        case .drop: return .drop
        case .closeWork: return .whole
        default: return .selection
        }
    }

    private var content: PopContent? {
        guard let s = pop.sourceKey, let t = pop.thingID,
              let c = PopContent(source: s, thingID: t, data: data, state: state, now: data.now,
                                 workOpen: shared.openWork ?? openWork) else { return nil }
        return menuOverride?(c) ?? c
    }

    /// The sharp copy scrolls and reports its frames; the blurred copies are drawn at its resting scroll and share its
    /// open stacks, so the home under a pop is the home that was there.
    private func home(skin: Double, bot: Double, sharp: Bool = false) -> some View {
        HomeScreen(data: data, height: height, stripPosition: stripPosition, fixedScroll: sharp ? fixedScroll : (fixedScroll ?? shared.scrollY), botOpacity: bot,
                   onOpen: { s, t in pop.open(source: s, thing: t) },
                   // The source is the pop's plate while the pop is open (core.js `is-lifted`): hidden in both copies.
                   popSource: PopLayer.skips("hide") ? nil : pop.sourceKey, popSkin: 0,
                   onSources: { v in
                       // Only a real change is written: the sheet reads the sources, and an equal write would still
                       // notify it (an endless layout loop).
                       if pop.sources != v { pop.sources = v }
                       if let pin = pinned, !pop.isOpen, v[pin.source] != nil { pop.pin(source: pin.source, thing: pin.thing) }
                   },
                   onBot: bot > 0 ? onBot : nil, onBotLong: bot > 0 ? onBotLong : nil,
                   onOverview: { openSheet(past: false) },
                   onPast: { openSheet(past: true) },
                   onScroll: sharp ? { y in pop.scroll = y } : nil,
                   initialOpenWork: openWork, initialOpenGroups: openGroups, initialDayOpen: dayOpen,
                   shared: shared, reports: sharp)
    }
}

/// Opacity p (or 1 − p) on a stable subtree: the only view that reads the pop's progress for the home copies.
struct PFade<Content: View>: View {
    let pop: PopController
    let rising: Bool
    let content: Content
    init(pop: PopController, rising: Bool, @ViewBuilder content: () -> Content) {
        self.pop = pop; self.rising = rising; self.content = content()
    }
    // Only the modifier reads p, so a frame changes the opacity and nothing else: building the content inside a body that
    // reads p rebuilt and re-laid out both home copies every frame (2026-12-01: 2 HomeScreen bodies a frame during a pop;
    // now 4 per run, and the pop's main-thread time fell to a third on the simulator).
    var body: some View { content.modifier(PFadeOpacity(pop: pop, rising: rising)) }
}

private struct PFadeOpacity: ViewModifier {
    let pop: PopController
    let rising: Bool
    func body(content: Content) -> some View {
        let p = pop.p.value
        content.opacity(rising ? p : 1 - p)
    }
}

/// The coordinate space a sheet (overview, past) measures its card in: the full screen, the pop's own space.
let sheetSpace = "sheet"

/// Opacity from a spring driver's progress (or 1 − it) on a stable subtree: the only view that reads it per frame.
struct DriverFade<Content: View>: View {
    let driver: SpringDriver
    let rising: Bool
    let content: Content
    init(driver: SpringDriver, rising: Bool, @ViewBuilder content: () -> Content) {
        self.driver = driver; self.rising = rising; self.content = content()
    }
    var body: some View { content.modifier(DriverFadeOpacity(driver: driver, rising: rising)) }   // as PFade
}

private struct DriverFadeOpacity: ViewModifier {
    let driver: SpringDriver
    let rising: Bool
    func body(content: Content) -> some View {
        let p = max(0, min(1, driver.value))
        content.opacity(rising ? p : 1 - p)
    }
}

/// The overview or the past coming forward: an ordinary pop (core.js openDue / openPast → popDrive from `dl:box` or
/// the past line, `apply` core.js:2516–2526). One plate from the source's rect to the card's, frame and corners on p;
/// on it two skins, the card's opaque from p 0 and the source's over it at 1 − ramp(p, plateSkinFade); a copy of the
/// source's content (the strip's cards and bar, or the past line) rides the plate at 1 − ramp(p, cloneFade), so the
/// strip stays itself while the plate covers it; the card's content rides it at ramp(p, cardContentIn). Both contents
/// are clipped to the plate. Feeling: the strip itself opens into the whole picture, and folds back into it.
struct SheetLayer<Clone: View, Content: View>: View {
    @Environment(\.world) private var world
    let sheet: SpringDriver
    let pop: PopController
    let source: String
    let past: Bool
    let size: CGSize
    /// The source's content at the given width, without its ground (core.js `d.clone`).
    @ViewBuilder let clone: (CGFloat) -> Clone
    @ViewBuilder let content: (@escaping (CGRect) -> Void) -> Content
    @State private var card: CGRect?

    var body: some View {
        let p = sheet.value, R = Tokens.Motion.Pop.self, S = Tokens.Surfaces.self, from = pop.sources[source] ?? .zero
        let to = card ?? CGRect(x: Tokens.Space.gutter, y: OverviewView.sheetTop, width: size.width - 2 * Tokens.Space.gutter, height: size.height / 2)
        let start = from == .zero ? to : from
        // The past line has no ground or corners of its own (core.js relR on `.o-past-line`): its skin is empty, the
        // card's skin is there from p 0, and the corners grow from square.
        let plate = MorphPlate(from: MorphLook(rect: start, surface: past ? Surface() : S.stripBox, area: world.palette.fg),
                               to: MorphLook(rect: to, surface: past ? S.pastCard : S.overviewCard, area: world.palette.fg),
                               progress: p, probe: ".o-pop-plate", skin: R.plateSkinFade)
        let r = plate.rect, corners = plate.corners
        let cloneOpacity = 1 - R.ramp(p, R.cloneFade), contentOpacity = R.ramp(p, R.cardContentIn)
        let _ = MotionProbe.shared.log(".o-pop-clone", CGRect(x: p, y: 0, width: 0, height: 0), opacity: cloneOpacity)
        let _ = MotionProbe.shared.log(".o-pop-card-content", CGRect(x: p, y: 0, width: 0, height: 0), opacity: contentOpacity)
        ZStack(alignment: .topLeading) {
            plate
            ZStack(alignment: .topLeading) {
                // Drawn only while it shows (it is a whole strip; from p .45 on it is gone).
                if cloneOpacity > 0 {
                    clone(start.width)
                        .frame(width: start.width, height: start.height, alignment: .topLeading)
                        .offset(x: r.minX, y: r.minY)
                        .opacity(cloneOpacity)
                        .allowsHitTesting(false)
                }
                // Sub-point changes are ignored: the content rides the plate, and its own frame wobbles by fractions of a
                // point while it does (writing those back re-laid the sheet without end).
                content { r in if card.map({ abs($0.minX - r.minX) + abs($0.minY - r.minY) + abs($0.width - r.width) + abs($0.height - r.height) > 1 }) ?? true { card = r } }
                    .frame(width: size.width, height: size.height)
                    .offset(x: r.minX - to.minX, y: r.minY - to.minY)
                    .opacity(contentOpacity)
                    .allowsHitTesting(sheet.target == 1)
            }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            .mask(alignment: .topLeading) {
                corners.shape.frame(width: max(0, r.width), height: max(0, r.height)).offset(x: r.minX, y: r.minY)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }
}
