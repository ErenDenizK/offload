import SwiftUI

/// The calendar leaf (design_spec §5.5): cream body, a band in the area colour with the weekday, the day number
/// below. Geometry from `Tokens.Leaf`, layers from `Tokens.Surfaces.leaf*`, type from `Tokens.Text.leaf*`.
struct LeafView: View {
    let area: Tokens.AreaKey
    let weekday: String
    let day: String
    var small = false
    /// Between the two forms (0 small, 1 regular): size, band, both texts and the plates go together, so a leaf
    /// carried from a strip card (small) to a pop's head (regular) grows as one element and nothing snaps (D70 #2).
    /// nil: the form `small` names.
    var form: Double? = nil
    @Environment(\.world) private var world

    var body: some View {
        let L = Tokens.Leaf.self, S = Tokens.Surfaces.self, T = Tokens.Text.self
        let t = form ?? (small ? 0 : 1)
        let size = CGSize(width: Self.mix(L.smallSize.width, L.size.width, t), height: Self.mix(L.smallSize.height, L.size.height, t))
        let band = Self.mix(L.smallBand, L.band, t)
        let w = world, a = w.marks[area]
        let bandText = Self.role(L.smallBandText, T.leafBand, t)
        let dayText = Self.role(L.smallDayText, T.leafDay, t)
        let daySurface = Surface.morph(S.leafSmallDay, a, S.leafDay, a, t, in: w)
        VStack(spacing: 0) {
            Text(verbatim: weekday.uppercased(with: Words.textLocale))
                .font(bandText.font).tracking(bandText.tracking)
                .foregroundStyle(w.resolve(S.leafBand.text ?? .fixed(w.palette.ink), area: a).color)
                .frame(width: size.width, height: band)
                .background(Plate(surface: S.leafBand, area: a))
            Text(verbatim: day)
                .font(dayText.font).tracking(dayText.tracking)   // one line: no CSS line box inside the leaf
                .foregroundStyle(w.resolve(daySurface.text ?? .fixed(w.palette.ink), area: a).color)
                .frame(width: size.width, height: size.height - band)
        }
        .frame(width: size.width, height: size.height)
        .clipShape(SVGShape(d: L.path, viewBox: L.size))   // the path scales to the frame (small leaf too)
        .background(Plate(surface: Surface.morph(S.leafSmall, a, S.leaf, a, t, in: w), area: a))
        .accessibilityHidden(true)
    }

    private static func mix(_ a: CGFloat, _ b: CGFloat, _ t: Double) -> CGFloat { a + (b - a) * t }
    private static func role(_ a: Tokens.TextRole, _ b: Tokens.TextRole, _ t: Double) -> Tokens.TextRole {
        Tokens.TextRole(size: mix(a.size, b.size, t), cssWeight: Int(mix(CGFloat(a.cssWeight), CGFloat(b.cssWeight), t).rounded()),
                        lineHeight: nil, tracking: mix(a.tracking, b.tracking, t))
    }
}

/// Applies a text role (size, weight, tracking, line box).
struct TextRoleModifier: ViewModifier {
    let role: Tokens.TextRole
    var size: CGFloat? = nil
    /// A part whose measured box is shorter than the role's line box (Surfaces.<part>.size height).
    var lineHeight: CGFloat? = nil
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.typeScaleCap) private var cap
    func body(content: Content) -> some View {
        let k = TypeStudy.factor(typeSize, cap: cap)
        let r = Tokens.TextRole(size: (size ?? role.size) * k, cssWeight: role.cssWeight, lineHeight: (lineHeight ?? role.lineHeight).map { $0 * k }, tracking: role.tracking)
        r.apply(content)
    }
}

/// The text-size study (docs/handoff/access_type_contrast_2026-12-10.md, part 2), behind `-dynamicTypeStudy`: text
/// roles follow the system's text size from the standard size up, never below it, the scale capped at `maxScale`
/// (Accessibility Large and above sit at the cap). Off, or at the standard size, the factor is exactly 1.
enum TypeStudy {
    static let on = ProcessInfo.processInfo.arguments.contains("-dynamicTypeStudy")
    static let maxScale: CGFloat = 1.35
    /// The system body size per text size (Apple's HIG table), over the standard size's 17.
    private static func body(_ s: DynamicTypeSize) -> CGFloat {
        switch s {
        case .xSmall, .small, .medium, .large: return 17
        case .xLarge: return 19
        case .xxLarge: return 21
        case .xxxLarge: return 23
        case .accessibility1: return 28
        default: return 33
        }
    }
    static func factor(_ s: DynamicTypeSize, cap: CGFloat = maxScale) -> CGFloat {
        guard on else { return 1 }
        return min(cap, maxScale, body(s) / 17)
    }
}

private struct TypeScaleCapKey: EnvironmentKey { static let defaultValue: CGFloat = TypeStudy.maxScale }
extension EnvironmentValues {
    /// Chrome read as a shape keeps its text at most this much larger (the day bar 1, the strip's cards 1.15).
    var typeScaleCap: CGFloat { get { self[TypeScaleCapKey.self] } set { self[TypeScaleCapKey.self] = newValue } }
}
