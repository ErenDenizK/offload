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
            sourceSurface = source.hasPrefix("share:") && workOpen ? Tokens.Surfaces.shareAttached : RowView.plate(row.form)
        } else if let g = (data.groups + (data.waiting.map { [$0] } ?? []) + data.ahead).first(where: { $0.items.contains { $0.id == source } }) {
            let square = GroupPieces.isSquare(GroupPieces.layout(g.items, width: 0).first { $0.contains { $0.id == source } } ?? [])
            sourceSurface = square ? Tokens.Surfaces.pieceSquare : Tokens.Surfaces.piece
            if let it = g.items.first(where: { $0.id == source }) { sourcePiece = (it, square) }
        }
    }
}

/// The home with its pop: the sharp home, a blurred copy that is always in the hierarchy at opacity p (blur present
/// from the first visible frame, never inserted on demand), and the pop layer above both.
struct HomeWithPop: View {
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
    @State private var own = PopController()
    @State private var shared = HomeShared()
    @State private var overview = false
    @State private var past = false
    /// The overview's (or the past's) progress on `pop`, both ways (design_spec §5.9).
    @State private var sheet = SpringDriver(Tokens.Motion.pop, value: 0)
    private var pop: PopController { controller ?? own }

    var body: some View {
        GeometryReader { geo in
            // Only the small fades read p each frame; the two home copies change only when a pop opens or closes
            // (step 9: reading p here rebuilt both copies every frame: p50 49 ms on the simulator).
            // The home copies never change for a pop: the plate covers the source, and the resting bot is drawn here.
            ZStack(alignment: .topLeading) {
                PFade(pop: pop, rising: false) {
                    // The sharp home gives way to the sheet's blurred copy on the sheet's own p (never at once).
                    DriverFade(driver: sheet, rising: false) {
                        home(skin: 1, bot: restingBot && !pop.isOpen ? 1 : 0, sharp: true).environment(\.botStill, pop.isOpen || overview || past)
                    }
                }
                PFade(pop: pop, rising: true) { home(skin: 1, bot: 0).blur(radius: Tokens.Blur.scrim) }   // no bot under the blur: its own blur filter made every frame cost ~45 ms
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)   // a picture of the home, not a second home for VoiceOver
                if overview || past {
                    // Over the blurred home (its copy present from the first frame at opacity p); a tap outside closes.
                    DriverFade(driver: sheet, rising: true) {
                        ZStack {
                            home(skin: 1, bot: 0).blur(radius: Tokens.Blur.scrim).allowsHitTesting(false).accessibilityHidden(true)
                            Tokens.Surfaces.scrim.ground!.resolve(Tokens.Palette.fg).color
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture(perform: closeSheet)
                    // The card grows out of the strip's plate (or the past line) and returns into it on `pop`
                    // (design_spec §5.9; core.js openDue → popDrive from dl:box).
                    SheetLayer(sheet: sheet, pop: pop, source: past ? "past" : "dl:box", past: past, size: geo.size) {
                        if past { PastView(state: state, today: data.now.day, onClose: closeSheet, plated: false, onCard: $0) }
                        else { OverviewView(items: data.deadlines, today: data.now.day, onClose: closeSheet, plated: false, onCard: $0) }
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
    private func closeSheet() {
        sheet.go(to: 0)
        sheet.onFrame = { [sheet] v in
            guard sheet.target == 0, v <= 0.001 else { return }
            MainActor.assumeIsolated { overview = false; past = false; sheet.onFrame = nil }
        }
    }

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
                   popSource: pop.sourceKey, popSkin: 0,
                   onSources: { v in
                       // Only a real change is written: the sheet reads the sources, and an equal write would still
                       // notify it (an endless layout loop).
                       if pop.sources != v { pop.sources = v }
                       if let pin = pinned, !pop.isOpen, v[pin.source] != nil { pop.pin(source: pin.source, thing: pin.thing) }
                   },
                   onBot: bot > 0 ? onBot : nil, onBotLong: bot > 0 ? onBotLong : nil,
                   onOverview: { openSheet(past: false) },
                   onPast: { openSheet(past: true) },
                   initialOpenWork: openWork, initialOpenGroups: openGroups, initialDayOpen: dayOpen,
                   shared: shared, reports: sharp)
    }
}

/// Opacity p (or 1 − p) on a stable subtree: the only view that reads the pop's progress for the home copies.
struct PFade<Content: View>: View {
    let pop: PopController
    let rising: Bool
    @ViewBuilder let content: () -> Content
    var body: some View {
        let p = pop.p.value
        content().opacity(rising ? p : 1 - p)
    }
}

/// The coordinate space a sheet (overview, past) measures its card in: the full screen, the pop's own space.
let sheetSpace = "sheet"

/// Opacity from a spring driver's progress (or 1 − it) on a stable subtree: the only view that reads it per frame.
struct DriverFade<Content: View>: View {
    let driver: SpringDriver
    let rising: Bool
    @ViewBuilder let content: () -> Content
    var body: some View {
        let p = max(0, min(1, driver.value))
        content().opacity(rising ? p : 1 - p)
    }
}

/// The overview or the past coming forward: one plate from the source's rect (the strip's plate, the past line) to
/// the card's, frame and corners and ground on p; the card's content rides the plate, clipped to it, fading in
/// with the pop's card ramp. The plate itself is there only from p 0 to `appear` up (design_spec §5.9 "fading only
/// in the last 30 %"): the strip under it stays itself as the plate leaves and lands.
struct SheetLayer<Content: View>: View {
    let sheet: SpringDriver
    let pop: PopController
    let source: String
    let past: Bool
    let size: CGSize
    @ViewBuilder let content: (@escaping (CGRect) -> Void) -> Content
    @State private var card: CGRect?

    /// TEMP: not a prototype number. The prototype's overview is a popDrive pop (core.js:2212 openDue → popDrive): its
    /// plate is never faded (core.js:2516–2526 apply; core.css:453), only its source skin, 1 − ramp(p, .05, .7)
    /// (core.js:2522). 0…0.3 reads design_spec.md:206–207 ("fading only in the last 30 % (from p .7)"); open with the lead.
    static var appear: ClosedRange<Double> { 0...0.3 }

    var body: some View {
        let p = sheet.value, R = Tokens.Motion.Pop.self, S = Tokens.Surfaces.self, from = pop.sources[source] ?? .zero
        let to = card ?? CGRect(x: Tokens.Space.gutter, y: OverviewView.sheetTop, width: size.width - 2 * Tokens.Space.gutter, height: size.height / 2)
        let plate = MorphPlate(from: MorphLook(rect: from == .zero ? to : from, surface: past ? S.pastCard : S.stripBox, area: Tokens.Palette.fg),
                               to: MorphLook(rect: to, surface: past ? S.pastCard : S.overviewCard, area: Tokens.Palette.fg),
                               progress: p, probe: ".o-pop-plate")
        let r = plate.rect, corners = plate.surface.corners ?? .square
        ZStack(alignment: .topLeading) {
            plate.opacity(Morph.ramp(p, Self.appear))
            // Sub-point changes are ignored: the content rides the plate, and its own frame wobbles by fractions of a
            // point while it does (writing those back re-laid the sheet without end).
            content { r in if card.map({ abs($0.minX - r.minX) + abs($0.minY - r.minY) + abs($0.width - r.width) + abs($0.height - r.height) > 1 }) ?? true { card = r } }
                .frame(width: size.width, height: size.height)
                .offset(x: r.minX - to.minX, y: r.minY - to.minY)
                .opacity(R.ramp(p, R.cardContentIn))
                .mask(alignment: .topLeading) {
                    corners.shape.frame(width: max(0, r.width), height: max(0, r.height)).offset(x: r.minX, y: r.minY)
                }
                .allowsHitTesting(sheet.target == 1)
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
    }
}
