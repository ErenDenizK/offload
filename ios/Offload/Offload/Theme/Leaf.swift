import SwiftUI

/// The calendar leaf (design_spec §5.5): cream body, a band in the area colour with the weekday, the day number
/// below. Geometry from `Tokens.Leaf`, layers from `Tokens.Surfaces.leaf*`, type from `Tokens.Text.leaf*`.
struct LeafView: View {
    let area: Tokens.AreaKey
    let weekday: String
    let day: String
    var small = false

    var body: some View {
        let L = Tokens.Leaf.self, S = Tokens.Surfaces.self
        let size = small ? L.smallSize : L.size
        let band = small ? L.smallBand : L.band
        let a = Tokens.areaColor(area)
        // The small leaf's own type sizes are not in Tokens yet (asked of the lead): it uses the leaf's roles.
        let bandText = Tokens.Text.leafBand
        let dayText = Tokens.Text.leafDay
        let daySurface = small ? S.leafSmallDay : S.leafDay
        VStack(spacing: 0) {
            Text(verbatim: weekday.uppercased(with: Locale(identifier: "tr_TR")))
                .modifier(TextRoleModifier(role: bandText))
                .foregroundStyle((S.leafBand.text ?? .fixed(Tokens.Palette.ink)).resolve(a).color)
                .frame(width: size.width, height: band)
                .background(Plate(surface: S.leafBand, area: a))
            Text(verbatim: day)
                .modifier(TextRoleModifier(role: dayText))
                .foregroundStyle((daySurface.text ?? .fixed(Tokens.Palette.ink)).resolve(a).color)
                .frame(width: size.width, height: size.height - band)
        }
        .frame(width: size.width, height: size.height)
        .clipShape(SVGShape(d: L.path, viewBox: L.size).scale(x: size.width / L.size.width, y: size.height / L.size.height, anchor: .topLeading))
        .background(Plate(surface: small ? S.leafSmall : S.leaf, area: a))
        .accessibilityHidden(true)
    }
}

/// Applies a text role (size, weight, tracking, line box).
struct TextRoleModifier: ViewModifier {
    let role: Tokens.TextRole
    var size: CGFloat? = nil
    func body(content: Content) -> some View {
        let r = size.map { Tokens.TextRole(size: $0, cssWeight: role.cssWeight, lineHeight: role.lineHeight, tracking: role.tracking) } ?? role
        r.apply(content)
    }
}
