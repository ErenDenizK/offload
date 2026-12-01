import SwiftUI

/// The world picker (§65, T87 #2–3; replaces §63's zoom-out): he stays in his real home at full size. A sideways
/// swipe anywhere on the home changes the world under the finger, the way the first worlds prototype did; vertical
/// scrolling stays the home's. One control at the bottom centre joins the world's dots and the fullness slider;
/// "Tamam" sits at the bottom right. While it is open the bot works up in the top of the screen (HomeView).
/// Feeling: the room changes around you; you never leave it.
@MainActor @Observable
final class WorldPickerState {
    @ObservationIgnored weak var model: AppModel?
    /// The swipe's progress toward the next world (+1) or the previous one (−1), on the change of world's spring.
    let swipe = SpringDriver(Spring(mass: 1, stiffness: AppModel.worldSpring, damping: 2 * AppModel.worldSpring.squareRoot()), value: 0)
    var width: CGFloat = 390
    /// When the world last changed: its name shows for a moment.
    var changedAt = Date.distantPast
    @ObservationIgnored private var axis: Axis?

    init() { swipe.onFrame = { [weak self] _ in self?.frame() } }

    var worlds: [WorldID] { WorldID.allCases }
    var index: Int { model.flatMap { worlds.firstIndex(of: $0.worldID) } ?? 0 }
    private var neighbour: Int? { let j = index + (swipe.value > 0 ? 1 : -1); return swipe.value != 0 && worlds.indices.contains(j) ? j : nil }
    /// The world the dots show: the nearer one while the finger is between two.
    var shown: Int { neighbour.map { abs(swipe.value) > 0.5 ? $0 : index } ?? index }

    /// A drag on the home: the first move decides; a sideways one is the world's, a vertical one the scroll's.
    func changed(_ t: CGSize) {
        guard let model, model.picking else { return }
        if axis == nil { axis = abs(t.width) > abs(t.height) ? .horizontal : .vertical }
        guard axis == .horizontal else { return }
        var p = -t.width / max(1, width)
        if !worlds.indices.contains(index + (p > 0 ? 1 : -1)) { p *= 0.15 }   // no neighbour: a short rubber band
        swipe.hold(at: max(-1, min(1, p)))
        frame()
    }

    func ended(_ v: DragGesture.Value) {
        defer { axis = nil }
        guard axis == .horizontal, let model else { return }
        let p = swipe.value, flung = -v.predictedEndTranslation.width / max(1, width), dir: Double = p > 0 ? 1 : -1
        let goes = worlds.indices.contains(index + Int(dir)) && (abs(p) > 0.35 || abs(flung) > 0.6) && flung * dir > 0
        if UIAccessibility.isReduceMotionEnabled {
            swipe.hold(at: 0); model.previewWorld(model.worldID, t: 0)
            if goes { arrive(index + Int(dir)) }
            return
        }
        swipe.go(to: goes ? dir : 0)
    }

    func step(_ d: Int) {
        guard worlds.indices.contains(index + d) else { return }
        if UIAccessibility.isReduceMotionEnabled { arrive(index + d) } else { swipe.go(to: Double(d)) }
    }

    /// Each frame of the swipe: the app's world mixes toward the neighbour; at ±1 the neighbour becomes the world.
    private func frame() {
        guard let model else { return }
        let t = swipe.target
        if abs(t) == 1, abs(swipe.value - t) < 0.001, abs(swipe.velocity) < 0.01, let j = neighbour {
            swipe.hold(at: 0)
            arrive(j)
            return
        }
        if let j = neighbour { model.previewWorld(worlds[j], t: abs(swipe.value)) } else { model.previewWorld(model.worldID, t: 0) }
    }

    /// The new world is his (stored at once; the preview already shows it, so nothing jumps).
    private func arrive(_ j: Int) {
        model?.worldID = worlds[j]
        changedAt = Date()
    }
}

/// The home's sideways swipe while the picker is open (simultaneous with the scroll).
struct PickerSwipe: ViewModifier {
    let picker: WorldPickerState
    let on: Bool
    func body(content: Content) -> some View {
        content.simultaneousGesture(DragGesture(minimumDistance: NativeChoices.Picker.slop)
            .onChanged { picker.changed($0.translation) }
            .onEnded { picker.ended($0) }, including: on ? .all : .subviews)
    }
}

/// The one control (dots and fullness) at the bottom centre, and "Tamam" at the bottom right.
struct WorldPickerBar: View {
    let picker: WorldPickerState
    var onDone: () -> Void
    @Environment(AppModel.self) private var model
    @Environment(\.world) private var world

    var body: some View {
        let S = Tokens.Surfaces.self, P = NativeChoices.Picker.self
        let bottom = -(S.controls.origin?.y ?? 0) - S.ctl.size[1].pt   // the stage controls' line
        ZStack(alignment: .bottom) {
            // The world's name, for a moment after it changes (one short line, no title bar).
            TimelineView(.periodic(from: picker.changedAt, by: 0.25)) { tl in
                let on = tl.date.timeIntervalSince(picker.changedAt) < P.nameFor
                Text(model.worldID.name).modifier(TextRoleModifier(role: Tokens.Text.sectionLabel))
                    .foregroundStyle(world.resolve(S.ctl.text!, area: world.palette.fg).color)
                    .opacity(on ? 1 : 0)
                    .animation(.easeInOut(duration: Tokens.Motion.reducedMotionFade), value: on)
            }
            .padding(.bottom, bottom + S.ctl.size[1].pt + Tokens.Space.gutter / 2)
            bar.padding(.bottom, bottom)
            HStack {
                Spacer()
                Text(String(localized: "picker.done")).modifier(TextRoleModifier(role: Tokens.Text.pieceFull))
                    .foregroundStyle(world.resolve(S.ctlKeyOn.text!, area: world.palette.fg).color)
                    .padding(.horizontal, Tokens.Space.gutter)
                    .frame(height: S.ctl.size[1].pt)
                    .background(Plate(surface: S.ctlKeyOn))
                    .pressTap(onDone)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityIdentifier("picker.done")
            }
            .padding(.horizontal, Tokens.Space.gutter)
            .padding(.bottom, bottom)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }

    /// Dots for the worlds, then the fullness track with its thumb, on one clay pill.
    private var bar: some View {
        let S = Tokens.Surfaces.self, P = NativeChoices.Picker.self, h = S.ctl.size[1].pt
        let fg = world.resolve(S.ctl.text!, area: world.palette.fg)
        return HStack(spacing: Tokens.Space.gutter / 2) {
            HStack(spacing: P.dot) {
                ForEach(picker.worlds.indices, id: \.self) { i in
                    Circle().fill(fg.color.opacity(i == picker.shown ? 1 : 0.35)).frame(width: P.dot, height: P.dot)
                }
            }
            .accessibilityElement()
            .accessibilityLabel(Text(model.worldID.name))
            .accessibilityIdentifier("picker.name")
            .accessibilityAdjustableAction { d in picker.step(d == .increment ? 1 : -1) }
            ClaySlider(value: Binding(get: { model.fullness }, set: { model.fullness = $0 }), width: P.track)
                .accessibilityLabel(String(localized: "picker.fullness"))
                .accessibilityValue(Text(World.stopName(model.worldID, model.fullness)))
        }
        .padding(.horizontal, Tokens.Space.gutter * 3 / 4)
        .frame(height: h)
        .background(Plate(surface: S.ctl))
    }
}

/// Our slider (§65: no stock controls): a recessed groove and a clay thumb, flat in the plane (§58).
struct ClaySlider: View {
    @Binding var value: Double
    var width: CGFloat
    var range: ClosedRange<Double> = 0...1
    @Environment(\.world) private var world

    var body: some View {
        let S = Tokens.Surfaces.self, P = NativeChoices.Picker.self, k = P.thumb
        let q = (value - range.lowerBound) / (range.upperBound - range.lowerBound)
        let ink = world.resolve(S.ctl.text!, area: world.palette.fg).color
        ZStack(alignment: .leading) {
            Capsule().fill(ink.opacity(0.18)).frame(height: P.groove)
            Capsule().fill(ink.opacity(0.55)).frame(width: max(P.groove, (width - k) * q + k / 2), height: P.groove)
            Plate(surface: S.ctlKeyOn).frame(width: k, height: k).offset(x: (width - k) * q)
        }
        .frame(width: width, height: S.ctl.size[1].pt)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0).onChanged { g in
            let f = min(1, max(0, (g.location.x - k / 2) / (width - k)))
            value = range.lowerBound + f * (range.upperBound - range.lowerBound)
        })
        .accessibilityElement()
        .accessibilityAdjustableAction { d in
            let s = (range.upperBound - range.lowerBound) / 10
            value = min(range.upperBound, max(range.lowerBound, value + (d == .increment ? s : -s)))
        }
    }
}
