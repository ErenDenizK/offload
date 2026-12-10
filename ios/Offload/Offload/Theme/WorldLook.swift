import SwiftUI

/// The current world in the environment (docs/handoff/WORLDS.md §4.1): every colour a view draws is read from it.
/// The app model owns the choice and sets it at the root; anything without a model (the Gallery, previews) gets
/// stone at fullness 0, which is today's app value for value.
private struct WorldKey: EnvironmentKey { static let defaultValue = Tones.lifted(World.stone(0)) }

private struct WorldFadeKey: EnvironmentKey { static let defaultValue: WorldFade? = nil }

extension EnvironmentValues {
    var world: World {
        get { self[WorldKey.self] }
        set { self[WorldKey.self] = newValue }
    }
    /// A change of world in progress (the light draws both pictures); nil at rest.
    var worldFade: WorldFade? {
        get { self[WorldFadeKey.self] }
        set { self[WorldFadeKey.self] = newValue }
    }
}

/// A change of world (WORLDS.md §4.5, step 5): the world left, the world arrived at, and how far (0…1) on one spring.
/// The colours read `World.mix(from, to, t)`; the light draws `from`'s picture and `to`'s over it at `t`.
struct WorldFade: Equatable {
    var from: World
    var to: World
    var t: Double
}

extension World {
    /// Two worlds mixed for a change of world: every colour in OKLab and every number linearly, as inside a world
    /// (World.lerp). The light function and the floor are not mixed (each picture keeps its own): they are `b`'s
    /// past halfway, but the light view draws both pictures and never reads them from the mix.
    static func mix(_ a: World, _ b: World, _ t: Double) -> World {
        if t <= 0 { return a }
        if t >= 1 { return b }
        let la = a.light, lb = b.light, n = { (x: Double, y: Double) in x + (y - x) * t }
        return World(id: t < 0.5 ? a.id : b.id, fullness: n(a.fullness, b.fullness),
                     palette: .lerp(a.palette, b.palette, t), room: .lerp(a.room, b.room, t), material: .lerp(a.material, b.material, t),
                     plates: .lerp(a.plates, b.plates, t), cream: .lerp(a.cream, b.cream, t), marks: .lerp(a.marks, b.marks, t),
                     bot: .lerp(a.bot, b.bot, t),
                     light: Light(function: t < 0.5 ? la.function : lb.function, floor: t < 0.5 ? la.floor : lb.floor,
                                  swell: n(la.swell, lb.swell), scale: n(la.scale, lb.scale), speed: n(la.speed, lb.speed), warm: n(la.warm, lb.warm)))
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

extension WorldID {
    /// The world's name as he sees it (settings, the picker).
    var name: String {
        switch self {
        case .stone: return String(localized: "world.stone")
        case .water: return String(localized: "world.water")
        }
    }
}

extension World {
    /// The named stop nearest to a fullness (Erik ve kayısı, Lamba, … ; Lagün, Derin deniz).
    static func stopName(_ id: WorldID, _ fullness: Double) -> String {
        let name = stops(id).min { abs($0.at - fullness) < abs($1.at - fullness) }?.name ?? ""
        switch name {   // the generated names are Turkish; the catalog holds both
        case "Erik ve kayısı": return String(localized: "world.stop.plum")
        case "Lamba": return String(localized: "world.stop.lamp")
        case "Mücevher": return String(localized: "world.stop.jewel")
        case "Lagün": return String(localized: "world.stop.lagoon")
        case "Derin deniz": return String(localized: "world.stop.deep")
        default: return name
        }
    }
}

private struct WaitingWordsKey: EnvironmentKey { static let defaultValue = 0 }
extension EnvironmentValues {
    /// §79: how many held sentences wait to be placed (the session's queue); the home shows one quiet line.
    var waitingWords: Int { get { self[WaitingWordsKey.self] } set { self[WaitingWordsKey.self] = newValue } }
}

/// §79: "1 söz bekliyor; bağlanınca yerleştiririm." in the second tone, under the day line; nothing when none wait.
struct WaitingWordsLine: View {
    @Environment(\.world) private var world
    @Environment(\.waitingWords) private var count
    var body: some View {
        if count > 0 {
            Text(String(localized: "home.waiting \(count)"))
                .modifier(TextRoleModifier(role: Tokens.Text.headerSub))
                .foregroundStyle(world.palette.fg2.color)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, Tokens.Gap.Header.sentenceToSub)
                .accessibilityIdentifier("home.waiting")
                .transition(.opacity)
        }
    }
}

/// §91: after an answer given from a notification, one line in the second tone under the day line, with "Geri al"
/// while the Session allows it. Nothing for an ask he did not answer, or for "Kalsın".
struct AskNoticeLine: View {
    @Environment(\.world) private var world
    @Environment(AppModel.self) private var model
    var body: some View {
        if let n = model.session.askNotice {
            HStack(alignment: .firstTextBaseline, spacing: Tokens.Gap.Header.sentenceToSub * 2) {
                Text(Words.askNotice(n))
                    .modifier(TextRoleModifier(role: Tokens.Text.headerSub))
                    .foregroundStyle(world.palette.fg2.color)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("home.askNotice")
                if model.session.canUndoAsk {
                    Text(String(localized: "bot.undo"))
                        .modifier(TextRoleModifier(role: Tokens.Text.headerSub))
                        .foregroundStyle(world.palette.accent.color)
                        .fixedSize()
                        .contentShape(Rectangle())
                        .pressTap { withAnimation(Anim.spring(Tokens.Motion.settle)) { model.send(.undo) } }
                        .accessibilityAddTraits(.isButton)
                        .accessibilityIdentifier("home.askNotice.undo")
                }
            }
            .padding(.top, Tokens.Gap.Header.sentenceToSub)
            .transition(.opacity)
        }
    }
}

private struct PickingKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    /// The world picker is open (§65): the home's own sideways drags (the strip) give way to the world's swipe.
    var picking: Bool { get { self[PickingKey.self] } set { self[PickingKey.self] = newValue } }
}

/// 5.2: Debug `-reduceTransparency` stands in for the phone's setting (the simulator's cannot be set per launch).
enum A11y {
    /// Debug `-reduceMotion` stands in for the phone's Reduce Motion (the recordings of the still pose).
    static let forceReduceMotion: Bool = {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-reduceMotion")
        #else
        false
        #endif
    }()
    static let forceReduceTransparency: Bool = {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-reduceTransparency")
        #else
        false
        #endif
    }()
}

/// 5.2: with Reduce Transparency on, a covered home is not drawn blurred: the world's veil ground, opaque, stands in.
struct OpaqueVeil: View {
    @Environment(\.world) private var world
    var body: some View {
        let c = world.resolve(Tokens.Surfaces.stageVeil.ground!, area: world.palette.fg)
        RGBA(unit: c.r, c.g, c.b, 1).color.ignoresSafeArea()
    }
}
