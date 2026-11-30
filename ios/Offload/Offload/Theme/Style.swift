import SwiftUI

/// The one place a view gets a state colour (design_spec §3): views ask `style(for: state, area:)` and never hold a
/// colour of their own. Every value comes from the current world (`World.palette`, `World.derive`: the OKLab recipes
/// of `Tokens.Derive` read with that world; docs/handoff/WORLDS.md §4.2).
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

func style(for state: LookState, area: Tokens.AreaKey, in w: World) -> ThingStyle {
    let P = w.palette
    func D(_ r: Tokens.Role) -> RGBA { w.derive(r, area: area) }
    switch state {
    case .open, .share, .passed, .soon, .placed:
        return ThingStyle(ground: D(.plateGround), tint: D(.plateTint), markFill: D(.markOpenFill), markCheck: nil,
                          title: P.fg, detail: P.fg2, areaWord: D(.areaNameText), leafBand: D(.leafBand))
    case .undated, .quiet:
        return ThingStyle(ground: nil, tint: nil, markFill: D(.markUndatedFill), markCheck: nil,
                          title: P.fg2, detail: P.fg3, areaWord: D(.areaNameText), leafBand: D(.leafBand))
    case .done:
        // The quiet well's own colour is not in Tokens yet (asked of the lead); ground stays nil until then.
        return ThingStyle(ground: nil, tint: nil, markFill: D(.markDoneFill), markCheck: D(.markDoneCheck),
                          title: P.fg3, detail: P.fg3, areaWord: D(.areaNameText), leafBand: D(.leafBand))
    case .dropped:
        return ThingStyle(ground: nil, tint: nil, markFill: D(.markDoneFill), markCheck: nil,
                          title: P.fg4, detail: P.fg3, areaWord: D(.areaNameText), leafBand: D(.leafBand))
    }
}

/// Other derived grounds that are not a row's state.
enum Grounds {
    static func stripCard(_ area: Tokens.AreaKey, in w: World) -> RGBA { w.derive(.stripCardGround, area: area) }
    static func piece(_ area: Tokens.AreaKey, in w: World) -> RGBA { w.derive(.pieceGround, area: area) }
    static func workDayDone(_ area: Tokens.AreaKey, in w: World) -> RGBA { w.derive(.workDayDone, area: area) }
    static func highlight(_ area: Tokens.AreaKey, in w: World) -> RGBA { w.derive(.highlightGround, area: area) }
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
