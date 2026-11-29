import SwiftUI

/// The bot at rest (design_spec §5.11, parked): the plain still ball drawn from `Tokens.Bot` (viewBox 100), no
/// behaviour. Its place and size come from `Tokens.Surfaces.bot`.
struct BotView: View {
    var body: some View {
        let s = Tokens.Surfaces.bot
        Canvas { ctx, size in
            let k = size.width / 100
            ctx.scaleBy(x: k, y: k)
            for e in Tokens.Bot.elements { BotDrawing.draw(e, in: &ctx) }
        }
        .frame(width: s.size[0].pt, height: s.size[1].pt)
        .accessibilityHidden(true)
    }
}

enum BotDrawing {
    static func num(_ e: [String: String], _ k: String) -> CGFloat { CGFloat(Double(e[k] ?? "") ?? 0) }

    static func draw(_ e: [String: String], in ctx: inout GraphicsContext) {
        let path: Path
        switch e["tag"] {
        case "ellipse":
            let cx = num(e, "cx"), cy = num(e, "cy"), rx = num(e, "rx"), ry = num(e, "ry")
            path = Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: 2 * rx, height: 2 * ry))
        case "circle":
            let cx = num(e, "cx"), cy = num(e, "cy"), r = num(e, "r")
            path = Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r))
        case "path":
            path = SVGPath.path(e["d"] ?? "")
        default:
            return
        }
        var l = ctx
        if let o = e["opacity"], let v = Double(o) { l.opacity = v }
        if e["filter"] != nil { l.addFilter(.blur(radius: Tokens.Bot.softBlur)) }
        guard let fill = e["fill"] else { return }
        if fill.hasPrefix("url(#") {
            let id = String(fill.dropFirst(5).dropLast())
            l.fill(path, with: MarkDrawing.shading(.gradient(id), box: path.boundingRect, area: Tokens.areaColor(.okul)))
        } else if let c = cssColor(fill) {
            l.fill(path, with: .color(c.color))
        }
    }

    /// "#rrggbb" or "rgba(r,g,b,a)" as the bot's element data writes them.
    static func cssColor(_ s: String) -> RGBA? {
        if s.hasPrefix("#"), s.count == 7, let v = Int(s.dropFirst(), radix: 16) {
            return RGBA((v >> 16) & 255, (v >> 8) & 255, v & 255, 1)
        }
        if s.hasPrefix("rgba(") {
            let p = s.dropFirst(5).dropLast().split(separator: ",").map { Double($0.trimmingCharacters(in: .whitespaces)) ?? 0 }
            if p.count == 4 { return RGBA(Int(p[0]), Int(p[1]), Int(p[2]), p[3]) }
        }
        return nil
    }
}

/// The home's bottom fade (Surfaces.homeFade): a mask over the scrolling column, so content thins out above the bot.
/// The mask's one linear layer, its stops resolved against the height as CSS does.
struct HomeFade: View {
    var body: some View {
        GeometryReader { geo in
            let g = Tokens.Surfaces.homeFade.mask.first.map {
                PlateGeometry.gradient($0.stops, ray: geo.size.height, area: Tokens.Palette.fg, fontSize: Tokens.TypeScale.body)
            } ?? Gradient(colors: [.black])
            LinearGradient(gradient: g, startPoint: .top, endPoint: .bottom)
        }
    }
}
