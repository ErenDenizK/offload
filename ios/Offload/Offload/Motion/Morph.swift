import SwiftUI

/// The morph engine (design_spec §5.8 "shared-element motion", §7; the prototype's FLIP `render` and `popDrive`).
///
/// One element per thing: its frame, corners, fill and shadow are interpolated by one spring progress from a source
/// look to a target look (`MorphLook`), drawn as one plate (`MorphPlate`, or `MorphSkin` when layout gives the
/// frame). Parts present in both states move as matched elements with their own interpolated frames (the work's
/// days, the day line's pieces, a group's pieces); parts present in one state only fade inside the flight's early or
/// late window (`Morph.fadeOut` / `Morph.fadeIn`). Two plates never cross-fade for the same thing: where two surfaces
/// differ in their layers, the one plate's ground and shadows are interpolated and its fill layers weighed by progress.
///
/// The progress is a spring from `Tokens.Motion` through `Anim.spring` (SwiftUI's `Animation.spring` keeps value and
/// velocity on retarget) or a `SpringDriver` (the same rule for the drivers SwiftUI does not animate). Every morph
/// logs its in-flight frame and corners to the motion probe under the key its recording uses.
enum Morph {
    static func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }

    static func lerp(_ a: CGRect, _ b: CGRect, _ t: Double) -> CGRect {
        let t = CGFloat(t)
        return CGRect(x: a.minX + (b.minX - a.minX) * t, y: a.minY + (b.minY - a.minY) * t,
                      width: a.width + (b.width - a.width) * t, height: a.height + (b.height - a.height) * t)
    }

    /// Corners follow the progress clamped to 0…1 (a spring's overshoot never cuts a corner past either shape).
    static func lerp(_ a: Corners, _ b: Corners, _ t: Double) -> Corners {
        let t = max(0, min(1, t))
        return Corners(lerp(a.topLeft, b.topLeft, t), lerp(a.topRight, b.topRight, t),
                       lerp(a.bottomRight, b.bottomRight, t), lerp(a.bottomLeft, b.bottomLeft, t))
    }

    /// Colours mix premultiplied (a transparent end takes the other end's colour, so nothing greys in between).
    static func lerp(_ a: RGBA, _ b: RGBA, _ t: Double) -> RGBA {
        let t = max(0, min(1, t)), al = lerp(a.a, b.a, t)
        guard al > 0 else { return RGBA(unit: b.r, b.g, b.b, 0) }
        func c(_ x: Double, _ y: Double) -> Double { (x * a.a * (1 - t) + y * b.a * t) / al }
        return RGBA(unit: c(a.r, b.r), c(a.g, b.g), c(a.b, b.b), al)
    }

    /// ramp(p, a, b) from the pop's tokens: 0 below a, 1 above b.
    static func ramp(_ p: Double, _ r: ClosedRange<Double>) -> Double { Tokens.Motion.Pop.ramp(p, r) }

    /// A part that exists only in the source fades out in the flight's first third; one that exists only in the
    /// target fades in in its last third.
    static let early: ClosedRange<Double> = 0...(1.0 / 3)
    static let late: ClosedRange<Double> = (2.0 / 3)...1
    static func fadeOut(_ p: Double) -> Double { 1 - ramp(p, early) }
    static func fadeIn(_ p: Double) -> Double { ramp(p, late) }
}

/// One end of a morph: where the thing is and how it is drawn there.
struct MorphLook: Equatable {
    var rect: CGRect
    var surface: Surface
    var area: RGBA

    static func == (a: MorphLook, b: MorphLook) -> Bool { a.rect == b.rect && a.surface == b.surface && a.area == b.area }
}

extension Corners {
    static let square = Corners(0, 0, 0, 0)
    /// The box with these corners, as a shape to clip a morph's content to.
    var shape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(cornerRadii: RectangleCornerRadii(topLeading: topLeft, bottomLeading: bottomLeft,
                                                                bottomTrailing: bottomRight, topTrailing: topRight), style: .circular)
    }
}

extension Surface {
    /// The surface between `a` (t = 0) and `b` (t = 1), every paint resolved with its own end's area: ground and
    /// shadows interpolated layer by layer (a layer one side lacks comes in from transparent), fill layers that match
    /// in kind interpolated stop by stop, the others weighed by the progress; corners, border and opacity
    /// interpolated. The result is one surface: one plate, never two. Every paint is resolved in the world `w`
    /// (each end dressed first, `World.dress`).
    static func morph(_ a: Surface, _ aArea: RGBA, _ b: Surface, _ bArea: RGBA, _ t: Double, in w: World) -> Surface {
        let t = max(0, min(1, t)), a = w.dress(a), b = w.dress(b)
        var s = Surface()
        let clear = RGBA(unit: 0, 0, 0, 0)
        let ga = a.ground.map { w.resolve($0, area: aArea) }, gb = b.ground.map { w.resolve($0, area: bArea) }
        if ga != nil || gb != nil { s.ground = .fixed(Morph.lerp(ga ?? clear, gb ?? clear, t)) }
        s.fills = fills(a.fills, aArea, b.fills, bArea, t, w)
        s.shadows = shadows(a.shadows.filter { !$0.inset }, aArea, b.shadows.filter { !$0.inset }, bArea, t, w)
            + shadows(a.shadows.filter(\.inset), aArea, b.shadows.filter(\.inset), bArea, t, w)
        if a.corners != nil || b.corners != nil { s.corners = Morph.lerp(a.corners ?? .square, b.corners ?? .square, t) }
        if a.border != nil || b.border != nil {
            let wa = a.border?.width ?? 0, wb = b.border?.width ?? 0
            let ca = a.border.map { w.resolve($0.paint, area: aArea) } ?? clear, cb = b.border.map { w.resolve($0.paint, area: bArea) } ?? clear
            s.border = Border(width: Morph.lerp(wa, wb, t), paint: .fixed(Morph.lerp(a.border == nil ? RGBA(unit: cb.r, cb.g, cb.b, 0) : ca,
                                                                                       b.border == nil ? RGBA(unit: ca.r, ca.g, ca.b, 0) : cb, t)))
        }
        s.opacity = Morph.lerp(a.opacity, b.opacity, t)
        return s
    }

    private static func shadows(_ a: [LayerShadow], _ aArea: RGBA, _ b: [LayerShadow], _ bArea: RGBA, _ t: Double, _ w: World) -> [LayerShadow] {
        (0..<max(a.count, b.count)).map { i in
            let x = i < a.count ? a[i] : nil, y = i < b.count ? b[i] : nil
            let p = x ?? y!, q = y ?? x!
            let cp = x.map { w.resolve($0.paint, area: aArea) }, cq = y.map { w.resolve($0.paint, area: bArea) }
            let c0 = cp ?? RGBA(unit: cq!.r, cq!.g, cq!.b, 0), c1 = cq ?? RGBA(unit: cp!.r, cp!.g, cp!.b, 0)
            return LayerShadow(inset: p.inset, x: Morph.lerp(p.x, q.x, t), y: Morph.lerp(p.y, q.y, t), blur: Morph.lerp(p.blur, q.blur, t),
                               spread: Morph.lerp(p.spread, q.spread, t), paint: .fixed(Morph.lerp(c0, c1, t)))
        }
    }

    private static func fills(_ a: [Fill], _ aArea: RGBA, _ b: [Fill], _ bArea: RGBA, _ t: Double, _ w: World) -> [Fill] {
        let same = a.count == b.count && zip(a, b).allSatisfy { x, y in x.kind == y.kind && x.stops.count == y.stops.count && x.stops.map(\.at) == y.stops.map(\.at) }
        if same {
            return zip(a, b).map { x, y in
                x.with(stops: zip(x.stops, y.stops).map { GradientStop(paint: .fixed(Morph.lerp(w.resolve($0.paint, area: aArea), w.resolve($1.paint, area: bArea), t)), at: $0.at) })
            }
        }
        // CSS order, first on top: the target's layers over the source's, each weighed by its end's share.
        return b.map { $0.weighed(t, bArea, w) } + a.map { $0.weighed(1 - t, aArea, w) }
    }
}

extension Fill {
    func with(stops: [GradientStop]) -> Fill {
        switch kind {
        case .linear(let angle):
            return Fill(linearAngle: angle, stops: stops, layerSize: layerSize, layerPosition: layerPosition, repeats: repeats)
        case .radial(let extent, let circle, let size, let center):
            return Fill(radialExtent: extent, circle: circle, size: size, center: center, stops: stops, layerSize: layerSize,
                        layerPosition: layerPosition, repeats: repeats)
        }
    }

    /// The layer with every stop's alpha times `k`, its paints resolved with `area` in the world `w`.
    func weighed(_ k: Double, _ area: RGBA, _ w: World) -> Fill {
        with(stops: stops.map { s in let c = w.resolve(s.paint, area: area); return GradientStop(paint: .fixed(RGBA(unit: c.r, c.g, c.b, c.a * k)), at: s.at) })
    }
}

/// The one plate of a thing that travels: frame, corners, fill and shadow from `from` to `to` by `progress`, placed in
/// its parent's top-leading coordinates (the parent spans the shared space both rects are measured in).
struct MorphPlate: View, @preconcurrency Animatable {
    let from: MorphLook
    let to: MorphLook
    var progress: Double
    /// The probe key its recording uses (nil: not logged).
    var probe: String? = nil
    /// Where the parent's origin is in `motionSpace` (the probe logs there).
    var probeOrigin: CGPoint = .zero

    /// Two skins on the one plate (core.js popDrive: `.o-pop-plate` with `i.is-dest` under `i.is-src`): the target's
    /// surface is there at full from p 0, the source's lies over it at 1 − ramp(p, skin); frame and corners still
    /// follow p. Nil: one surface interpolated on p (the default above).
    var skin: ClosedRange<Double>? = nil
    @Environment(\.world) private var world
    var animatableData: Double { get { progress } set { progress = newValue } }

    var rect: CGRect { Morph.lerp(from.rect, to.rect, progress) }
    var surface: Surface {
        guard skin != nil else { return Surface.morph(from.surface, from.area, to.surface, to.area, progress, in: world) }
        var s = to.surface; s.corners = corners; return s
    }
    private var sourceSkin: Surface { var s = from.surface; s.corners = corners; return s }
    /// The corners on p (clamped), whichever way the surface is drawn.
    var corners: Corners { Morph.lerp(from.surface.corners ?? .square, to.surface.corners ?? .square, progress) }

    var body: some View {
        let r = rect, s = surface
        if let probe { let o = probeOrigin; MainActor.assumeIsolated { MotionProbe.shared.log(probe, r.offsetBy(dx: o.x, dy: o.y), corners: s.corners) } }
        return ZStack(alignment: .topLeading) {
            Plate(surface: s, area: to.area)
            if let skin {
                Plate(surface: sourceSkin, area: from.area).opacity(1 - Morph.ramp(progress, skin))
            }
        }
            .frame(width: max(0, r.width), height: max(0, r.height))
            .offset(x: r.minX, y: r.minY)
    }
}

/// The one plate behind a thing whose frame comes from layout (the work's backing): the surface morphs from `from` to
/// `to` by `progress`, on the same spring as the layout it fills.
struct MorphSkin: View, @preconcurrency Animatable {
    let from: Surface
    let to: Surface
    var area: RGBA
    var progress: Double
    @Environment(\.world) private var world
    var animatableData: Double { get { progress } set { progress = newValue } }

    var body: some View {
        Plate(surface: Surface.morph(from, area, to, area, progress, in: world), area: area)
    }
}

/// A position kept outside observation (written from geometry without redrawing).
final class OriginBox { var p: CGPoint = .zero }
