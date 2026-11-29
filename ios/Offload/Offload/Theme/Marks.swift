import SwiftUI

/// The mark states as `Tokens.Marks` names them.
enum MarkLook: String, CaseIterable, Sendable { case open, done, undated, dropped, share }

/// A thing's mark: the area's shape in one of five states, drawn from `Tokens.Marks` path data in its 24 viewBox
/// at the 25 pt drawn size, with the state's drop-shadow recipe (Surfaces.markRaised / markQuiet).
struct MarkView: View {
    let area: Tokens.AreaKey
    let state: MarkLook
    /// True while the finger is down: the mark squashes (Tokens.Marks.press*).
    var pressed = false
    /// The pressable it sits in is held down (PressTap): the mark answers with its own squash.
    @Environment(\.pressing) private var pressing

    var body: some View {
        let size = Tokens.Marks.drawnSize
        Canvas { ctx, sz in
            let k = sz.width / Tokens.Marks.viewBox
            ctx.scaleBy(x: k, y: k)
            MarkDrawing.draw(area: area, state: state, in: &ctx)
        }
        .frame(width: size, height: size)
        .cssFilters(MarkDrawing.filters(state))
        .scaleEffect(pressed || pressing ? Tokens.Marks.pressScale : CGSize(width: 1, height: 1))
        .offset(y: pressed || pressing ? Tokens.Marks.pressShift : 0)
        .animation(.easeOut(duration: Tokens.Marks.pressDuration), value: pressed || pressing)
        .accessibilityHidden(true)
    }
}

enum MarkDrawing {
    static func filters(_ state: MarkLook) -> [FilterOp] {
        switch Tokens.Marks.shadowClass[state.rawValue] ?? "" {
        case "kil-mk-r": return Tokens.Surfaces.markRaised.filters
        case "kil-mk-q": return Tokens.Surfaces.markQuiet.filters
        default: return []
        }
    }

    /// Draws the state's elements back to front, in viewBox units.
    static func draw(area: Tokens.AreaKey, state: MarkLook, in ctx: inout GraphicsContext) {
        let areaColor = Tokens.areaColor(area)
        let shape = SVGPath.path(Tokens.Marks.shape[area] ?? "")
        for e in Tokens.Marks.states[state.rawValue] ?? [] {
            var path: Path
            switch e.geometry {
            case .shape: path = shape
            case .path(let d): path = SVGPath.path(d)
            case .rect(let x, let y, let w, let h, let r):
                path = Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r, style: .circular)
            case .circle(let cx, let cy, let r):
                path = Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r))
            }
            if let t = e.transform { path = path.applying(CGAffineTransform(a: t.a, b: 0, c: 0, d: t.d, tx: t.tx, ty: t.ty)) }
            var l = ctx
            l.opacity = e.opacity
            let box = path.boundingRect
            if let f = e.fill { l.fill(path, with: shading(f, box: box, area: areaColor)) }
            if let s = e.stroke {
                l.stroke(path, with: shading(s, box: box, area: areaColor),
                         style: StrokeStyle(lineWidth: e.strokeWidth, lineCap: .round, lineJoin: .round))
            }
        }
    }

    /// SVG paint → shading. Gradients are in objectBoundingBox units of the element they paint.
    static func shading(_ p: MarkPaint, box: CGRect, area: RGBA) -> GraphicsContext.Shading {
        switch p {
        case .fixed(let c): return .color(c.color)
        case .role(let r): return .color(r.apply(area).color)
        case .gradient(let id):
            guard let g = Tokens.Marks.gradients[id] ?? Tokens.Bot.gradients[id] else { return .color(.clear) }
            let grad = Gradient(stops: g.stops.map { Gradient.Stop(color: $0.color.color, location: $0.offset) })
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
