import SwiftUI

/// The mark states as `Tokens.Marks` names them.
enum MarkLook: String, CaseIterable, Sendable { case open, done, undated, dropped, share }

/// A thing's mark: the area's shape in one of five states, drawn from `Tokens.Marks` path data in its 24 viewBox
/// at the 25 pt drawn size, with the state's drop-shadow recipe (Surfaces.markRaised / markQuiet).
struct MarkView: View {
    let area: Tokens.AreaKey
    let state: MarkLook
    // No squash of its own on press (D59 #18, Eren): only the plate presses; the mark stays upright and rides it.
    // The prototype's Tokens.Marks.press* (1.08 × .84, 1 pt down) read as a tilt on the phone.
    @Environment(\.world) private var world

    var body: some View {
        let size = Tokens.Marks.drawnSize, w = world
        Canvas { ctx, sz in
            let k = sz.width / Tokens.Marks.viewBox
            ctx.scaleBy(x: k, y: k)
            MarkDrawing.draw(area: area, state: state, world: w, in: &ctx)
        }
        .frame(width: size, height: size)
        .cssFilters(MarkDrawing.filters(state))
        .accessibilityHidden(true)
    }
}

enum MarkDrawing {
    /// Each shape's shift (viewBox units) that puts its area centroid on the centre (12, 12), times the pull.
    /// Measured once from the path: a 0.1-unit grid of fill tests (winding rule).
    static let centring: [Tokens.AreaKey: CGSize] = {
        var out: [Tokens.AreaKey: CGSize] = [:]
        let v = Tokens.Marks.viewBox, half = v / 2, k = NativeChoices.markCentroidPull
        for (a, d) in Tokens.Marks.shape {
            let p = SVGPath.path(d).cgPath
            var sx = 0.0, sy = 0.0, n = 0.0
            var y = 0.05
            while y < v { var x = 0.05; while x < v { if p.contains(CGPoint(x: x, y: y)) { sx += x; sy += y; n += 1 }; x += 0.1 }; y += 0.1 }
            out[a] = n > 0 ? CGSize(width: (half - sx / n) * k, height: (half - sy / n) * k) : .zero
        }
        return out
    }()

    static func filters(_ state: MarkLook) -> [FilterOp] {
        switch Tokens.Marks.shadowClass[state.rawValue] ?? "" {
        case "kil-mk-r": return Tokens.Surfaces.markRaised.filters
        case "kil-mk-q": return Tokens.Surfaces.markQuiet.filters
        default: return []
        }
    }

    /// Draws the state's elements back to front, in viewBox units, in the world `w` (the area's colour is its mark).
    static func draw(area: Tokens.AreaKey, state: MarkLook, world w: World, in ctx: inout GraphicsContext) {
        // Optical centring (D51 #12, the Thursday moon): the shape's area centroid sits at the viewBox centre
        // (NativeChoices.markCentroidPull of the way), and what is drawn on the shape moves with it (done's check,
        // dropped's stroke); what sits beside it (share's badge, undated's dash) keeps its place. A shape with its
        // own transform (share's smaller shape) moves in its own units, before the transform.
        let c = centring[area] ?? .zero, onShape = state == .done || state == .dropped
        let mark = w.marks[area]
        let shape = SVGPath.path(Tokens.Marks.shape[area] ?? "")
        for e in Tokens.Marks.states[state.rawValue] ?? [] {
            var path: Path
            switch e.geometry {
            case .shape: path = shape.offsetBy(dx: c.width, dy: c.height)
            case .path(let d): path = SVGPath.path(d).offsetBy(dx: onShape ? c.width : 0, dy: onShape ? c.height : 0)
            case .rect(let x, let y, let w, let h, let r):
                path = Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r, style: .circular)
            case .circle(let cx, let cy, let r):
                path = Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r))
            }
            if let t = e.transform { path = path.applying(CGAffineTransform(a: t.a, b: 0, c: 0, d: t.d, tx: t.tx, ty: t.ty)) }
            var l = ctx
            l.opacity = e.opacity
            let box = path.boundingRect
            if let f = e.fill { l.fill(path, with: shading(f, box: box, area: mark, world: w)) }
            if let s = e.stroke {
                l.stroke(path, with: shading(s, box: box, area: mark, world: w),
                         style: StrokeStyle(lineWidth: e.strokeWidth, lineCap: .round, lineJoin: .round))
            }
        }
    }

    /// SVG paint → shading. Gradients are in objectBoundingBox units of the element they paint. Colours are this
    /// world's: a literal or a mark gradient repainted, a role derived, a bot gradient through `repaintBot`.
    static func shading(_ p: MarkPaint, box: CGRect, area: RGBA, world w: World) -> GraphicsContext.Shading {
        switch p {
        case .fixed(let c): return .color(w.repaint(c).color)
        case .role(let r): return .color(w.derive(r, area).color)
        case .gradient(let id):
            let mark = Tokens.Marks.gradients[id]
            guard let g = mark ?? Tokens.Bot.gradients[id] else { return .color(.clear) }
            func paint(_ c: RGBA) -> RGBA { mark != nil ? w.repaint(c) : w.repaintBot(c) }
            let grad = Gradient(stops: g.stops.map { Gradient.Stop(color: paint($0.color).color, location: $0.offset) })
            func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: box.minX + x * box.width, y: box.minY + y * box.height) }
            switch g.kind {
            case .linear(let x1, let y1, let x2, let y2):
                return .linearGradient(grad, startPoint: pt(x1, y1), endPoint: pt(x2, y2))
            case .radial(let cx, let cy, let r):
                // objectBoundingBox radius on a non-square box is elliptical; the marks' boxes are near square,
                // so the radius is taken on the mean side (noted in BUILD_LOG as a parity check item).
                return .radialGradient(grad, center: pt(cx, cy), startRadius: 0, endRadius: r * (box.width + box.height) / 2)
            }
        }
    }
}
