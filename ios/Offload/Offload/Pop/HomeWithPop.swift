import SwiftUI
import OffloadCore
import OffloadKit

extension PopContent {
    /// The pop of one thing, from the core: the head is the source's own row form (the row, the share, or a strip
    /// card's thing as a row), the sentence its note and facts, the choices what the core allows for its state.
    @MainActor init?(source: String, thingID: String, data: HomeData, state: OffloadState, now: Now) {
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
    private var pop: PopController { controller ?? own }

    var body: some View {
        GeometryReader { geo in
            // Only the small fades read p each frame; the two home copies change only when a pop opens or closes
            // (step 9: reading p here rebuilt both copies every frame: p50 49 ms on the simulator).
            // The home copies never change for a pop: the plate covers the source, and the resting bot is drawn here.
            ZStack(alignment: .topLeading) {
                PFade(pop: pop, rising: false) { home(skin: 1, bot: restingBot && !pop.isOpen ? 1 : 0, sharp: true).environment(\.botStill, pop.isOpen || overview || past) }
                    .opacity(overview || past ? 0 : 1)
                PFade(pop: pop, rising: true) { home(skin: 1, bot: 0).blur(radius: Tokens.Blur.scrim) }   // no bot under the blur: its own blur filter made every frame cost ~45 ms
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)   // a picture of the home, not a second home for VoiceOver
                if overview || past {
                    // Over the blurred home (the blur copy shown while the overview is up); a tap outside closes it.
                    ZStack {
                        home(skin: 1, bot: 0).blur(radius: Tokens.Blur.scrim).allowsHitTesting(false).accessibilityHidden(true)
                        Tokens.Surfaces.scrim.ground!.resolve(Tokens.Palette.fg).color
                    }
                    .contentShape(Rectangle())
                    .onTapGesture(perform: closeSheet)
                    .transition(.opacity)
                    Group {
                        if past { PastView(state: state, today: data.now.day, onClose: closeSheet) }
                        else { OverviewView(items: data.deadlines, today: data.now.day, onClose: closeSheet) }
                    }
                    .transition(.opacity.combined(with: .scale(scale: Tokens.Motion.StackPieces.spreadScale, anchor: .top)))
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
        .onAppear { if showOverview { overview = true }; if showPast { past = true } }
    }

    private func closeSheet() { withAnimation(Anim.spring(Tokens.Motion.popClose)) { overview = false; past = false } }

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
              let c = PopContent(source: s, thingID: t, data: data, state: state, now: data.now) else { return nil }
        return menuOverride?(c) ?? c
    }

    /// The sharp copy scrolls and reports its frames; the blurred copies are drawn at its resting scroll and share its
    /// open stacks, so the home under a pop is the home that was there.
    private func home(skin: Double, bot: Double, sharp: Bool = false) -> some View {
        HomeScreen(data: data, height: height, stripPosition: stripPosition, fixedScroll: sharp ? fixedScroll : (fixedScroll ?? shared.scrollY), botOpacity: bot,
                   onOpen: { s, t in pop.open(source: s, thing: t) },
                   popSource: nil, popSkin: skin,
                   onSources: { v in
                       pop.sources = v
                       if let pin = pinned, !pop.isOpen, v[pin.source] != nil { pop.pin(source: pin.source, thing: pin.thing) }
                   },
                   onBot: bot > 0 ? onBot : nil, onBotLong: bot > 0 ? onBotLong : nil,
                   onOverview: { withAnimation(Anim.spring(Tokens.Motion.pop)) { overview = true } },
                   onPast: { withAnimation(Anim.spring(Tokens.Motion.pop)) { past = true } },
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
