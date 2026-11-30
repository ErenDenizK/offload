import SwiftUI

/// The current world in the environment (docs/handoff/WORLDS.md §4.1): every colour a view draws is read from it.
/// The app model owns the choice and sets it at the root; anything without a model (the Gallery, previews) gets
/// stone at fullness 0, which is today's app value for value.
private struct WorldKey: EnvironmentKey { static let defaultValue = World.stone(0) }

extension EnvironmentValues {
    var world: World {
        get { self[WorldKey.self] }
        set { self[WorldKey.self] = newValue }
    }
}

extension World {
    /// A `Tokens.Surfaces` part dressed in this world where `repaint` is not enough (WORLDS.md §3, the three fields):
    /// the plates' top rim (the `inset 0 1 0 0` highlight at .067) reads `material.rim`, the quiet plate's 1.25 pt rim
    /// and ground read `plates.quietRim` / `quietGround`, the day bar's window ground reads `plates.dayBarWindow`.
    /// In stone(0) each field is the literal it replaces, so the part comes back as it went in.
    func dress(_ s: Surface) -> Surface {
        var s = s
        var quiet = false
        s.shadows = s.shadows.map { sh in
            guard sh.inset, case .fixed(let c) = sh.paint else { return sh }
            if sh.x == 0, sh.y == 1, sh.blur == 0, sh.spread == 0, c == World.rimLiteral {
                return LayerShadow(inset: true, x: 0, y: 1, blur: 0, spread: 0, paint: .fixed(material.rim))
            }
            if sh.x == 0, sh.y == 0, sh.blur == 0, sh.spread == 1.25, c == World.quietRimLiteral {
                quiet = true
                return LayerShadow(inset: true, x: 0, y: 0, blur: 0, spread: 1.25, paint: .fixed(plates.quietRim))
            }
            return sh
        }
        if quiet, s.ground == nil, plates.quietGround.a > 0 { s.ground = .fixed(plates.quietGround) }
        if case .fixed(let g)? = s.ground, g == World.dayBarWindowLiteral { s.ground = .fixed(plates.dayBarWindow) }
        return s
    }

    /// Today's literals for the three fields (Tokens.Surfaces: row…pastStack's rim, rowQuiet's rim, stripWindow's ground).
    private static let rimLiteral = RGBA(255, 240, 228, 0.067)
    private static let quietRimLiteral = RGBA(255, 240, 228, 0.11)
    private static let dayBarWindowLiteral = RGBA(247, 238, 228, 0.08)
}
