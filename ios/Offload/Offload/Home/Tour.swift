import SwiftUI

/// Feeling: "I put it there, look". After the stage closes, the bot takes what it understood to its places
/// (prototype `place` / `visit` / `endTour`, design_spec §5.10 "the tour"): up to five things, in home order, each
/// one revealed (its stack opens, the home scrolls only if it sits outside the comfortable band), the bot goes
/// beside it on `travel`, and a new thing leaves the bot and lands in its slot on `land` (from scale .35) and
/// glows in its colour for 4.2 s. The rest arrive together. Any touch finishes the tour at once.
@MainActor @Observable
final class TourState {
    /// New things not yet landed: drawn clear, at the bot, at scale .35.
    var pending: Set<String> = []
    /// Where each pending thing starts: the bot's centre minus the row's centre.
    var from: [String: CGSize] = [:]
    /// Things placed in this tour, with when their glow started.
    var glowAt: [String: Date] = [:]
    /// The thing being revealed: the home opens its stack and scrolls to it.
    var focus: String?
    /// The tour bot's centre and scale in home coordinates; nil while it is not out.
    var bot: CGPoint?
    /// A scroll the home makes to bring a thing into the comfortable band (bumped per request).
    var scroll: String?
    var scrollTick = 0
    /// §94.2: the scroll is made at once, unanimated (under the stage's blur, before the tour starts).
    var scrollInstant = false
    /// §94.3: where a new thing grows from (the side the bot stands on); nil: the old flight from `from`.
    var growFrom: [String: UnitPoint] = [:]
    /// Glows already passed on to a newer piece: they dim to half, so the newest mark stands out.
    var dimmed: Set<String> = []
    var botScale: CGFloat = 1
    /// The path's bow: an offset perpendicular to the way, out on `land`, back on `travel` (prototype travel).
    var bow: CGSize = .zero
    var active = false
    /// Bumped to finish the tour early (a touch).
    var cut = 0
    /// A moved thing the bot carries (D53 #8 "pick up, hold, carry"): drawn as it was where it was, then held under
    /// the bot (`held` 0 → 1 on `carry`), until it lands in its new place.
    var carried: Carried?
    var held: Double = 0
    /// The stacks open on the home (written by the sharp home): a thing in a closed stack gets the title stop.
    var openStacks: Set<String> = []
    /// Where the tour bot looks (rule 2's glance toward its next target), as the rig's gaze; nil: its own drift.
    var gaze: CGPoint?
    /// The bot's mood while it is away from its rest for something other than a tour (the world picker: at work).
    var mood: BotMood?
}

/// What the bot carries: the thing as a row, and the rect it is picked up from (where its pop closed).
struct Carried {
    let id: String
    let row: RowModel
    /// Measured at the home's scroll `scroll`: drawn in scroll-content coordinates (it moves with the home's scroll,
    /// as the row it was would have).
    let from: CGRect
    var scroll: CGFloat = 0
    /// Lifted from the stage's card (not from the home): it stays where it was on screen while the home scrolls.
    var fixed = false
    /// Where it is now on the home, at the home's live scroll.
    func rect(at liveScroll: CGFloat) -> CGRect { fixed ? from : from.offsetBy(dx: 0, dy: scroll - liveScroll) }
}

private struct TourKey: EnvironmentKey { static let defaultValue: TourState? = nil }
extension EnvironmentValues {
    var tour: TourState? { get { self[TourKey.self] } set { self[TourKey.self] = newValue } }
}

/// The landing of one placed thing and its glow (prototype `land` + `.is-placed`).
struct Landing: ViewModifier {
    let id: String
    /// The landed thing's own corners: the glow is clipped to its plate (prototype `border-radius: inherit`), a
    /// piece in a stack (12) as a row (18).
    var corners: Corners = Tokens.Surfaces.row.corners ?? .square
    @Environment(\.tour) private var tour
    /// §94.3 and the second reader's (d): local until the lead moves them into the tokens.
    static let growFrom: CGFloat = 0.6
    /// A waiting thing (not yet placed, not growing) is drawn at this scale about its centre.
    static let waitingScale: CGFloat = 0.35
    static let growSeconds: Double = 0.35
    static let dimmedShare: Double = 0.5

    func body(content: Content) -> some View {
        if let tour {
            let waiting = tour.pending.contains(id), grow = tour.growFrom[id], f = grow == nil ? tour.from[id] ?? .zero : .zero
            content
                .overlay {
                    if let at = tour.glowAt[id] {
                        PlacedGlow(id: id, at: at, corners: corners)
                            .opacity(tour.dimmed.contains(id) ? Self.dimmedShare : 1)
                    }
                }
                // §94.3: a new thing grows out of the bot's side (0.6 → 1 with a fade); a carried one flies from the bot.
                .scaleEffect(waiting ? (grow != nil ? Self.growFrom : Self.waitingScale) : 1, anchor: grow ?? .center)
                .offset(waiting ? f : .zero)
                .opacity(waiting ? 0 : 1)
        } else {
            content
        }
    }
}

/// Radial 120 × 70 at the mark (x 26), 26 % of the area colour; full for `glowFullShare` of `glow`, then out (e-exit).
struct PlacedGlow: View {
    let id: String
    let at: Date
    var corners: Corners = Tokens.Surfaces.row.corners ?? .square
    @Environment(\.placedArea) private var area
    @Environment(\.world) private var world
    @State private var on = 1.0
    @State private var landed = false
    static let duration = Tokens.Stage.Placed.glow
    static let washShare: Double = 0.16, edgeShare: Double = 0.75, edgeWidth: CGFloat = 1.5

    var body: some View {
        // A true ellipse 120 × 70 at the mark (prototype radial-gradient(120px 70px at 26px 50%)): the gradient is
        // drawn in a space squashed vertically, the box itself is not scaled.
        let c = world.derive(.placedGlow, area ?? world.palette.fg).color
        // §94.4: the mark must be picked out in a still: a wash over the whole plate and a lit edge in the area's
        // colour, with the prototype's radial at the mark on top. Shares local until the lead moves them into tokens.
        let lit = (area ?? world.palette.fg).color
        ZStack {
            corners.shape.fill(lit.opacity(Self.washShare))
            Canvas { ctx, size in
                var g = ctx
                g.translateBy(x: 26, y: size.height / 2)
                g.scaleBy(x: 1, y: 70.0 / 120.0)
                g.fill(Path(ellipseIn: CGRect(x: -120, y: -120, width: 240, height: 240)),
                       with: .radialGradient(Gradient(colors: [c, c.opacity(0)]), center: .zero, startRadius: 0, endRadius: 120))
            }
            corners.shape.stroke(lit.opacity(Self.edgeShare), lineWidth: Self.edgeWidth * 2)   // half of it inside the clip
        }
        .clipShape(corners.shape)
        // The light gathers where it landed (prototype emit('land')), once, from the glow's place on screen.
        .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }) { f in
            guard !landed, f.width > 0 else { return }
            landed = true
            LightInputs.shared.settle(at: CGPoint(x: f.midX, y: f.midY), in: HomeView.screenSize, now: CACurrentMediaTime())
        }
        .opacity(on)
        .allowsHitTesting(false)
        .onAppear {
            let age = Date().timeIntervalSince(at), hold = Self.duration * Tokens.Stage.Placed.glowFullShare
            withAnimation(.timingCurve(0.5, 0, 0.75, 0.3, duration: max(0.1, Self.duration - max(age, hold)))
                .delay(max(0, hold - age))) { on = 0 }
        }
    }
}

private struct PlacedAreaKey: EnvironmentKey { static let defaultValue: RGBA? = nil }
extension EnvironmentValues {
    /// The colour a placed glow takes (the row's area; nil: the world's text colour).
    var placedArea: RGBA? { get { self[PlacedAreaKey.self] } set { self[PlacedAreaKey.self] = newValue } }
}

/// The bow of a bot flight from `a` to `b` (prototype motion.travel: min(40, d × .08) × arc .5, to the side away from
/// the way down), or zero when it is too small to show.
func botBow(from a: CGPoint, to b: CGPoint) -> CGSize {
    let dx = b.x - a.x, dy = b.y - a.y, d = hypot(dx, dy)
    let A = min(40, d * 0.08) * 0.5
    guard d > 0, A > 2 else { return .zero }
    let nx = -dy / d, ny = dx / d, side: CGFloat = ny > 0 ? -1 : 1
    return CGSize(width: nx * A * side, height: ny * A * side)
}
