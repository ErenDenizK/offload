import SwiftUI
import WidgetKit
import OffloadCore

/// Feeds the home-screen widget (WidgetShare): after each save, the strip's next deadlines, worded and coloured
/// as the home draws them. Nothing happens in a build without the shared group (the widget is off by default:
/// ios/reports/widget_2026-12/FEASIBILITY.md).
@MainActor
enum WidgetFeed {
    static func update(_ state: OffloadState, now: Now, world: World, clockOffset: TimeInterval = 0) {
        guard Bundle.main.object(forInfoDictionaryKey: "OffloadShareGroup") != nil else { return }
        let S = Tokens.Surfaces.self
        let upcoming = Views.deadlines(state).filter {
            if case .daysLeft = Views.deadlineFact($0.deadline!, now: now) { return true } else { return false }
        }.prefix(6)
        let items = upcoming.map { t -> WidgetSnapshot.Item in
            let d = t.deadline!, key = Tokens.AreaKey(t.area), a = world.marks[key], leaf = leafTones(key, world)
            return WidgetSnapshot.Item(
                id: t.id.rawValue, title: t.title, areaName: Words.area(key), day: d.day.iso,
                onTheDay: d.time.map { Words.time($0, on: d.day) } ?? String(localized: "day.today"),
                weekday: Words.weekdayShort(d.day), dayNumber: Words.dayNumber(d.day),
                card: sample(ZStack { world.room.mid.color; Plate(surface: S.stripBox); Plate(surface: S.stripCard, area: a) }, world), areaText: tone(world.derive(.areaNameText, a)),
                dueText: tone(world.resolve(S.stripLeafHour.text!, area: a)), titleText: tone(world.resolve(S.stripName.text!, area: a)),
                leafBand: leaf.band, leafBandText: tone(world.resolve(S.leafBand.text ?? .fixed(world.palette.ink), area: a)),
                leafDay: leaf.day, leafDayText: tone(world.resolve(S.leafSmallDay.text ?? .fixed(world.palette.ink), area: a)))
        }
        let far = upcoming.map { now.day.days(until: $0.deadline!.day) }.max() ?? 0
        let snap = WidgetSnapshot(
            madeOn: now.day.iso, clockOffset: clockOffset, daysWords: (0...(far + 8)).map { String(localized: "due.days \($0)") },
            label: String(localized: "strip.label"), none: String(localized: "strip.none"),
            groundTop: tone(world.room.top), groundDeep: tone(world.room.deep),
            fg2: tone(world.palette.fg2), fg3: tone(world.palette.fg3), items: Array(items))
        if WidgetShare.write(snap) { WidgetCenter.shared.reloadTimelines(ofKind: WidgetShare.kind) }
    }

    private static func tone(_ c: RGBA) -> WidgetSnapshot.Tone { .init(r: c.r, g: c.g, b: c.b, a: c.a) }

    /// Plates are drawn (gradients, inset shadows): the widget gets the tone the home shows at the plate's middle.
    private static var cache: [String: WidgetSnapshot.Tone] = [:]
    private static func sample(_ v: some View, _ w: World, size: CGSize = CGSize(width: 60, height: 60), at p: CGPoint = CGPoint(x: 30, y: 30)) -> WidgetSnapshot.Tone {
        let r = ImageRenderer(content: v.frame(width: size.width, height: size.height).environment(\.world, w))
        r.scale = 1
        guard let img = r.cgImage, let px = pixel(img, at: p) else { return .init(r: 0, g: 0, b: 0, a: 0) }
        return px
    }
    private static func leafTones(_ k: Tokens.AreaKey, _ w: World) -> (band: WidgetSnapshot.Tone, day: WidgetSnapshot.Tone) {
        let id = "\(w.id)-\(w.fullness)-\(k.rawValue)"
        if let b = cache[id + "b"], let d = cache[id + "d"] { return (b, d) }
        let L = Tokens.Leaf.self, leaf = LeafView(area: k, weekday: " ", day: " ", small: true)
        let size = L.smallSize
        let b = sample(leaf, w, size: size, at: CGPoint(x: size.width / 2, y: L.smallBand / 2))
        let d = sample(leaf, w, size: size, at: CGPoint(x: size.width / 2, y: (size.height + L.smallBand) / 2))
        cache[id + "b"] = b; cache[id + "d"] = d
        return (b, d)
    }
    private static func pixel(_ img: CGImage, at p: CGPoint) -> WidgetSnapshot.Tone? {
        var buf = [UInt8](repeating: 0, count: 4)
        guard let ctx = CGContext(data: &buf, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.draw(img, in: CGRect(x: -p.x, y: p.y - CGFloat(img.height) + 1, width: CGFloat(img.width), height: CGFloat(img.height)))
        let a = Double(buf[3]) / 255
        guard a > 0 else { return .init(r: 0, g: 0, b: 0, a: 0) }
        return .init(r: Double(buf[0]) / 255 / a, g: Double(buf[1]) / 255 / a, b: Double(buf[2]) / 255 / a, a: a)
    }
}
