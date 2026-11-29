import SwiftUI

/// The one place a view gets a state colour (design_spec §3): views ask `style(for: state, area:)` and never hold a
/// colour of their own. Every value comes from `Tokens.Palette` and the OKLab recipes in `Tokens.Derive`.
enum LookState: String, CaseIterable, Sendable {
    case open, done, undated, dropped, share, passed, soon, quiet, placed
}

struct ThingStyle: Sendable {
    /// The plate's ground (nil: no ground, as the quiet and well forms).
    let ground: RGBA?
    /// The warm spot behind the mark.
    let tint: RGBA?
    let markFill: RGBA
    /// The done tick's stroke (done only).
    let markCheck: RGBA?
    let title: RGBA
    let detail: RGBA
    let areaWord: RGBA
    let leafBand: RGBA
}

func style(for state: LookState, area: Tokens.AreaKey) -> ThingStyle {
    let a = Tokens.areaColor(area)
    let P = Tokens.Palette.self, D = Tokens.Derive.self
    switch state {
    case .open, .share, .passed, .soon, .placed:
        return ThingStyle(ground: D.plateGround(a), tint: D.plateTint(a), markFill: D.markOpenFill(a), markCheck: nil,
                          title: P.fg, detail: P.fg2, areaWord: D.areaNameText(a), leafBand: D.leafBand(a))
    case .undated, .quiet:
        return ThingStyle(ground: nil, tint: nil, markFill: D.markUndatedFill(a), markCheck: nil,
                          title: P.fg2, detail: P.fg3, areaWord: D.areaNameText(a), leafBand: D.leafBand(a))
    case .done:
        // The quiet well's own colour is not in Tokens yet (asked of the lead); ground stays nil until then.
        return ThingStyle(ground: nil, tint: nil, markFill: D.markDoneFill(a), markCheck: D.markDoneCheck(a),
                          title: P.fg3, detail: P.fg3, areaWord: D.areaNameText(a), leafBand: D.leafBand(a))
    case .dropped:
        return ThingStyle(ground: nil, tint: nil, markFill: D.markDoneFill(a), markCheck: nil,
                          title: P.fg4, detail: P.fg3, areaWord: D.areaNameText(a), leafBand: D.leafBand(a))
    }
}

/// Other derived grounds that are not a row's state.
enum Grounds {
    static func stripCard(_ area: Tokens.AreaKey) -> RGBA { Tokens.Derive.stripCardGround(Tokens.areaColor(area)) }
    static func piece(_ area: Tokens.AreaKey) -> RGBA { Tokens.Derive.pieceGround(Tokens.areaColor(area)) }
    static func workDayDone(_ area: Tokens.AreaKey) -> RGBA { Tokens.Derive.workDayDone(Tokens.areaColor(area)) }
    static func highlight(_ area: Tokens.AreaKey) -> RGBA { Tokens.Derive.highlightGround(Tokens.areaColor(area)) }
}

extension Tokens.TextRole {
    /// The role's font (SF Pro Rounded at the role's variable weight). Weight changes inside a text need another
    /// role's font: SwiftUI's fontWeight does not apply to a font made from a UIFont.
    var uiFont: UIFont {
        let ui = UIFont.systemFont(ofSize: size, weight: UIFont.Weight(uiWeight))
        return ui.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? ui
    }

    /// Applies size, weight, tracking and the CSS line box: lines are `lineHeight` apart (lineSpacing) and the
    /// half-leading sits above the first and below the last line, so one line is exactly `lineHeight` tall.
    func apply<V: View>(_ v: V) -> some View {
        let ui = UIFont.systemFont(ofSize: size, weight: UIFont.Weight(uiWeight))
        let rounded = ui.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? ui
        let leading = (lineHeight ?? rounded.lineHeight) - rounded.lineHeight
        return v.font(Font(rounded)).tracking(tracking).lineSpacing(max(0, leading))
            .padding(.vertical, leading / 2)   // negative when the measured box is tighter than the font
    }
}
