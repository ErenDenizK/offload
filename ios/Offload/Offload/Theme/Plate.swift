import SwiftUI

/// Draws one `Tokens.Surfaces` part the way the browser paints its box (CSS order, bottom to top): outer shadows,
/// ground colour, background layers (last listed = lowest), inset shadows, border. Content goes on top.
/// Area colours (`Paint.role`) resolve with the thing's area. Nothing here holds a value of its own.
struct Plate: View {
    let surface: Surface
    var area: RGBA = Tokens.areaColor(.okul)
    var fontSize: Double = Tokens.TypeScale.body

    /// How far the outer shadows reach past the box: the Canvas is that much larger, or it would clip them.
    private var margin: CGFloat {
        surface.shadows.filter { !$0.inset }.map { abs($0.x) + abs($0.y) + $0.blur + max(0, $0.spread) }.max() ?? 0
    }

    var body: some View {
        let s = surface, m = margin
        Canvas { ctx, full in
            let size = CGSize(width: full.width - 2 * m, height: full.height - 2 * m)
            ctx.translateBy(x: m, y: m)
            let rect = CGRect(origin: .zero, size: size)
            let shape = PlateGeometry.path(rect, s.corners)
            // 1. outer shadows, clipped to outside the box (CSS box-shadow never shows under the box)
            for sh in s.shadows.reversed() where !sh.inset {
                ctx.drawLayer { l in
                    l.clip(to: Path(rect.insetBy(dx: -400, dy: -400)).subtracting(shape), style: FillStyle())
                    l.addFilter(.blur(radius: sh.blur / 2))
                    let grown = PlateGeometry.path(rect.insetBy(dx: -sh.spread, dy: -sh.spread), s.corners, grow: sh.spread)
                    l.fill(grown.offsetBy(dx: sh.x, dy: sh.y), with: .color(sh.paint.resolve(area).color))
                }
            }
            ctx.drawLayer { l in
                l.clip(to: shape)
                // 2. ground
                if let g = s.ground { l.fill(shape, with: .color(g.resolve(area).color)) }
                // 3. background layers, bottom first
                for f in s.fills.reversed() { PlateGeometry.paint(f, in: rect, area: area, fontSize: fontSize, ctx: &l) }
                // 4. inset shadows: a box with a hole the shape's size, offset and blurred, clipped inside
                for sh in s.shadows.reversed() where sh.inset {
                    l.drawLayer { k in
                        k.addFilter(.blur(radius: sh.blur / 2))
                        let hole = PlateGeometry.path(rect.insetBy(dx: sh.spread, dy: sh.spread), s.corners, grow: -sh.spread)
                            .offsetBy(dx: sh.x, dy: sh.y)
                        let frame = Path(rect.insetBy(dx: -40, dy: -40)).subtracting(hole)
                        k.fill(frame, with: .color(sh.paint.resolve(area).color))
                    }
                }
            }
            // 5. border, inside the box
            if let b = s.border, b.width > 0 {
                let inner = PlateGeometry.path(rect.insetBy(dx: b.width / 2, dy: b.width / 2), s.corners, grow: -b.width / 2)
                ctx.stroke(inner, with: .color(b.paint.resolve(area).color), lineWidth: b.width)
            }
        }
        .padding(-m)
        .opacity(s.opacity)
        .allowsHitTesting(false)
    }
}

extension View {
    /// Puts a surface behind the view, sized to it.
    func plate(_ s: Surface, area: RGBA = Tokens.areaColor(.okul), fontSize: Double = Tokens.TypeScale.body) -> some View {
        background(Plate(surface: s, area: area, fontSize: fontSize))
    }

    /// CSS `filter` operations on a whole view, in order (drop shadows follow the drawn shape, as CSS does).
    func cssFilters(_ ops: [FilterOp], area: RGBA = Tokens.areaColor(.okul)) -> some View {
        ops.reduce(AnyView(self)) { v, op in
            switch op {
            case .dropShadow(let s): return AnyView(v.shadow(color: s.paint.resolve(area).color, radius: s.blur / 2, x: s.x, y: s.y))
            case .brightness(let b): return AnyView(v.colorMultiply(Color(.sRGB, white: b, opacity: 1)))
            case .saturate(let s): return AnyView(v.saturation(s))
            case .blur(let r): return AnyView(v.blur(radius: r))
            case .contrast(let c): return AnyView(v.contrast(c))
            case .grayscale(let g): return AnyView(v.grayscale(g))
            }
        }
    }
}

enum PlateGeometry {
    /// The box with its CSS corner radii. `grow` widens each radius by the spread, as box-shadow spread does.
    static func path(_ r: CGRect, _ c: Corners?, grow: Double = 0) -> Path {
        guard let c else { return Path(r) }
        func g(_ v: Double) -> CGFloat { v > 0 ? max(0, v + grow) : 0 }
        let radii = RectangleCornerRadii(topLeading: g(c.topLeft), bottomLeading: g(c.bottomLeft),
                                         bottomTrailing: g(c.bottomRight), topTrailing: g(c.topRight))
        return UnevenRoundedRectangle(cornerRadii: radii, style: .circular).path(in: r)
    }

    static func paint(_ f: Fill, in rect: CGRect, area: RGBA, fontSize: Double, ctx: inout GraphicsContext) {
        switch f.kind {
        case .linear(let angle):
            // CSS: 0deg points up, 180deg down; the gradient line spans the box corners projected on it.
            let a = angle * .pi / 180
            let dir = CGPoint(x: sin(a), y: -cos(a))
            let len = abs(rect.width * dir.x) + abs(rect.height * dir.y)
            let c = CGPoint(x: rect.midX, y: rect.midY)
            let start = CGPoint(x: c.x - dir.x * len / 2, y: c.y - dir.y * len / 2)
            let end = CGPoint(x: c.x + dir.x * len / 2, y: c.y + dir.y * len / 2)
            let g = gradient(f.stops, ray: len, area: area, fontSize: fontSize)
            ctx.fill(Path(rect), with: .linearGradient(g, startPoint: start, endPoint: end))
        case .radial(let extent, let circle, let size, let center):
            let cx = center.count > 0 ? center[0].resolve(box: rect.width, fontSize: fontSize) : rect.width / 2
            let cy = center.count > 1 ? center[1].resolve(box: rect.height, fontSize: fontSize) : rect.height / 2
            var rx: Double, ry: Double
            if size.count >= 1, size[0].keyword == nil {
                rx = size[0].resolve(box: rect.width, fontSize: fontSize)
                ry = size.count > 1 ? size[1].resolve(box: rect.height, fontSize: fontSize) : rx
            } else {
                let dx = [cx, rect.width - cx], dy = [cy, rect.height - cy]
                switch extent ?? "farthest-corner" {
                case "closest-side":
                    rx = dx.min()!; ry = dy.min()!
                    if circle { rx = min(rx, ry); ry = rx }
                case "farthest-side":
                    rx = dx.max()!; ry = dy.max()!
                    if circle { rx = max(rx, ry); ry = rx }
                case "closest-corner":
                    let x = dx.min()!, y = dy.min()!
                    if circle { rx = hypot(x, y); ry = rx } else { rx = x * 2.squareRoot(); ry = y * 2.squareRoot() }
                default: // farthest-corner
                    let x = dx.max()!, y = dy.max()!
                    if circle { rx = hypot(x, y); ry = rx } else { rx = x * 2.squareRoot(); ry = y * 2.squareRoot() }
                }
            }
            guard rx > 0, ry > 0 else { return }
            let g = gradient(f.stops, ray: rx, area: area, fontSize: fontSize)
            var l = ctx
            l.translateBy(x: cx, y: cy)
            l.scaleBy(x: 1, y: ry / rx)
            let box = Path(CGRect(x: -cx, y: -cy * rx / ry, width: rect.width, height: rect.height * rx / ry))
            l.fill(box, with: .radialGradient(g, center: .zero, startRadius: 0, endRadius: rx))
        }
    }

    /// CSS colour-stop fix-up: missing positions spread evenly between known ones; first 0, last 100 %;
    /// positions never go backwards.
    static func gradient(_ stops: [GradientStop], ray: Double, area: RGBA, fontSize: Double) -> Gradient {
        var items: [(RGBA, Double?)] = []
        for s in stops {
            let c = s.paint.resolve(area)
            if s.at.isEmpty { items.append((c, nil)) }
            for l in s.at { items.append((c, ray > 0 ? l.resolve(box: ray, fontSize: fontSize) / ray : 0)) }
        }
        guard !items.isEmpty else { return Gradient(colors: []) }
        if items[0].1 == nil { items[0].1 = 0 }
        if items[items.count - 1].1 == nil { items[items.count - 1].1 = 1 }
        var last = 0.0
        for i in items.indices { if let v = items[i].1 { items[i].1 = max(v, last); last = items[i].1! } }
        var i = 0
        while i < items.count {
            if items[i].1 == nil {
                var j = i; while items[j].1 == nil { j += 1 }
                let a = items[i - 1].1!, b = items[j].1!, n = Double(j - i + 1)
                for k in i..<j { items[k].1 = a + (b - a) * Double(k - i + 1) / n }
                i = j
            }
            i += 1
        }
        return Gradient(stops: items.map { Gradient.Stop(color: $0.0.color, location: $0.1!) })
    }
}

private extension Path {
    func offsetBy(dx: CGFloat, dy: CGFloat) -> Path { applying(CGAffineTransform(translationX: dx, y: dy)) }
}

/// A plate whose corners morph between two shapes on a progress the caller animates (0 = `from`, 1 = `to`): the
/// work's backing (18 18 0 0 closed → 20 20 8 8 open) changes shape on the same spring as its frame, instead of
/// cross-fading two plates.
struct MorphPlate: View, @preconcurrency Animatable {
    let surface: Surface
    var area: RGBA = Tokens.areaColor(.okul)
    let from: Corners
    let to: Corners
    var progress: Double
    var animatableData: Double { get { progress } set { progress = newValue } }

    var body: some View {
        var s = surface
        let p = progress, l = { (a: Double, b: Double) in a + (b - a) * p }
        s.corners = Corners(l(from.topLeft, to.topLeft), l(from.topRight, to.topRight),
                            l(from.bottomRight, to.bottomRight), l(from.bottomLeft, to.bottomLeft))
        return Plate(surface: s, area: area)
    }
}
