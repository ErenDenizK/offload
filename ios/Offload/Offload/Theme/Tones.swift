import Foundation

/// The contrast study (§87, docs/handoff/access_type_contrast_2026-12-10.md), behind `-contrastStudy`: the third tone
/// lifted in each world, in its own hue (OKLab lightness only), until its worst measured case reaches 4.5 to 1; in
/// water the second tone by the same step, so the ladder stays apart; the off-state reminder examples less dim.
/// Steps from ios/reports/contrast_2026-12.md. Off: nothing changes.
/// §87 addendum: the second and third text tones as drawn, lifted from the worlds' values (design/worlds.json) in
/// their own hue (OKLab lightness only) so the third tone's worst measured case reads 4.5 to 1 (stone 3.87, water
/// 4.14 before; ios/reports/contrast_2026-12_study.md); in water the second by the same step, so the ladder stays
/// apart. Every world the app draws is made through `Tones.world` or lifted with `Tones.lifted`, so the picker's other
/// worlds and the first run carry it too. §87 second addendum: the lift moved into the design source (worlds.json,
/// tokens.json) and the generated Worlds.swift, so the steps are zero; the path stays for a later study.
enum Tones {
    /// OKLab lightness added per world: (fg3, fg2).
    static func lift(_ id: WorldID) -> (fg3: Double, fg2: Double) {
        switch id { case .stone: return (0, 0); case .water: return (0, 0) }   // §87 second addendum: the lift is in design/worlds.json now
    }

    static func world(_ id: WorldID, fullness: Double) -> World { lifted(World.world(id, fullness: fullness)) }

    static func lifted(_ w: World) -> World {
        let l = lift(w.id), P = w.palette
        let p = World.Palette(ink: P.ink, surface: P.surface, surface2: P.surface2, surface3: P.surface3, fg: P.fg,
                              fg2: P.fg2.lifted(l.fg2), fg3: P.fg3.lifted(l.fg3), fg4: P.fg4, on: P.on, accent: P.accent,
                              control: P.control, line: P.line, line2: P.line2, scrim: P.scrim, stageVeil: P.stageVeil)
        return World(id: w.id, fullness: w.fullness, palette: p, room: w.room, material: w.material, plates: w.plates,
                     cream: w.cream, marks: w.marks, bot: w.bot, light: w.light)
    }
}

extension RGBA {
    /// The same colour with its OKLab lightness raised by `dL` (hue and chroma kept).
    func lifted(_ dL: Double) -> RGBA {
        guard dL != 0 else { return self }
        func lin(_ c: Double) -> Double { c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        func srgb(_ c: Double) -> Double { let v = min(1, max(0, c)); return v <= 0.0031308 ? 12.92 * v : 1.055 * pow(v, 1 / 2.4) - 0.055 }
        let R = lin(r), G = lin(g), B = lin(b)
        let l = cbrt(0.4122214708 * R + 0.5363325363 * G + 0.0514459929 * B)
        let m = cbrt(0.2119034982 * R + 0.6806995451 * G + 0.1073969566 * B)
        let s = cbrt(0.0883024619 * R + 0.2817188376 * G + 0.6299787005 * B)
        let L = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s + dL
        let A = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
        let Bb = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
        let l2 = pow(L + 0.3963377774 * A + 0.2158037573 * Bb, 3), m2 = pow(L - 0.1055613458 * A - 0.0638541728 * Bb, 3)
        let s2 = pow(L - 0.0894841775 * A - 1.2914855480 * Bb, 3)
        return RGBA(unit: srgb(4.0767416621 * l2 - 3.3077115913 * m2 + 0.2309699292 * s2),
                    srgb(-1.2684380046 * l2 + 2.6097574011 * m2 - 0.3413193965 * s2),
                    srgb(-0.0041960863 * l2 - 0.7034186147 * m2 + 1.7076147010 * s2), a)
    }
}
