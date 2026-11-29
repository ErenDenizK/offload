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
        let bandText = small ? L.smallBandText : Tokens.Text.leafBand
        let dayText = small ? L.smallDayText : Tokens.Text.leafDay
        let daySurface = small ? S.leafSmallDay : S.leafDay
        VStack(spacing: 0) {
            Text(verbatim: weekday.uppercased(with: Locale(identifier: "tr_TR")))
                .font(bandText.font).tracking(bandText.tracking)
                .foregroundStyle((S.leafBand.text ?? .fixed(Tokens.Palette.ink)).resolve(a).color)
                .frame(width: size.width, height: band)
                .background(Plate(surface: S.leafBand, area: a))
            Text(verbatim: day)
                .font(dayText.font).tracking(dayText.tracking)   // one line: no CSS line box inside the leaf
                .foregroundStyle((daySurface.text ?? .fixed(Tokens.Palette.ink)).resolve(a).color)
                .frame(width: size.width, height: size.height - band)
        }
        .frame(width: size.width, height: size.height)
        .clipShape(SVGShape(d: L.path, viewBox: L.size))   // the path scales to the frame (small leaf too)
        .background(Plate(surface: small ? S.leafSmall : S.leaf, area: a))
        .accessibilityHidden(true)
    }
}

/// Applies a text role (size, weight, tracking, line box).
struct TextRoleModifier: ViewModifier {
    let role: Tokens.TextRole
    var size: CGFloat? = nil
    /// A part whose measured box is shorter than the role's line box (Surfaces.<part>.size height).
    var lineHeight: CGFloat? = nil
    func body(content: Content) -> some View {
        let r = Tokens.TextRole(size: size ?? role.size, cssWeight: role.cssWeight, lineHeight: lineHeight ?? role.lineHeight, tracking: role.tracking)
        r.apply(content)
    }
}
