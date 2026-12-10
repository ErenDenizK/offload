import SwiftUI

/// The world picker (§65, §66, T87 #2–3, T88 #4–5): he stays in his real home at full size and picks by gesture
/// only. Sideways changes the world under the finger, the way the first worlds prototype did; vertical changes the
/// fullness (up is fuller; the page itself never moves, T91 #5). The chrome: the
/// worlds' dots, centred at the bottom, and "Tamam" at the lower right. It teaches itself with a nudge. While it is
/// open the bot works up in the top of the screen (HomeView).
/// Feeling: the room changes around you; you never leave it.
@MainActor @Observable
final class WorldPickerState {
    @ObservationIgnored weak var model: AppModel?
    /// The swipe's progress toward the next world (+1) or the previous one (−1), on the change of world's spring.
    let swipe = SpringDriver(Spring(mass: 1, stiffness: AppModel.worldSpring, damping: 2 * AppModel.worldSpring.squareRoot()), value: 0)
    var size = CGSize(width: 390, height: 844)
    /// Onboarding (§66): "Tamam" waits until he has swiped once. Off in Settings.
    var requiresSwipeBeforeConfirm = false
    /// He has changed the world by a swipe since the picker opened.
    var swiped = false
    /// When the world last changed: its name shows for a moment.
    var changedAt = Date.distantPast
    var canConfirm: Bool { !requiresSwipeBeforeConfirm || swiped }
    /// The bar is on screen (its onAppear), and when the picker last opened: the first run's world step reopens a
    /// picker whose bar never came (a dead end without Tamam; cause open, lead 2026-12-10).
    @ObservationIgnored var barShown = false
    @ObservationIgnored var openedAt = Date.distantPast
    #if DEBUG
    /// `-dropPickerBarOnce`: the first opening draws no bar (the guard's test).
    var dropBarOnce = ProcessInfo.processInfo.arguments.contains("-dropPickerBarOnce")
    #endif
    @ObservationIgnored private var axis: Axis?
    @ObservationIgnored private var fullnessAtStart = 0.0
    @ObservationIgnored private var nudged = false

    /// While a gesture or a nudge runs, the home is shown as still copies, one per world (index 0 underneath), and
    /// only their opacities follow the finger; the light changes live. Recolouring the whole home on every step cost
    /// ~150 ms on the simulator (T88 #3): now it recolours once, when the gesture ends. Empty: the app's world.
    private(set) var layers: [World] = []
    private(set) var weights: [Double] = []
    private enum Kind: Equatable { case swipe(Int), fullness }
    @ObservationIgnored private var kind: Kind?

    private func swipeLayers(_ j: Int) {
        guard let model else { return }
        layers = [Tones.world(worlds[index], fullness: model.fullness), Tones.world(worlds[j], fullness: model.fullness)]
        weights = [1, 0]; kind = .swipe(j); model.heldWorld = layers[0]
    }

    /// The current world's named stops, stacked in order: between two stops the upper one fades in (the world mixes
    /// linearly between stops, so the picture is the same).
    private func fullnessLayers() {
        guard let model else { return }
        let stops = World.stops(model.worldID)
        layers = stops.map { Tones.lifted($0.world) }; kind = .fullness; model.heldWorld = layers[0]
        fullnessWeights(model.fullness)
    }

    private func fullnessWeights(_ f: Double) {
        guard let model else { return }
        let at = World.stops(model.worldID).map(\.at)
        weights = at.indices.map { k in
            if k == 0 || f >= at[k] { return 1 }
            return f > at[k - 1] ? (f - at[k - 1]) / (at[k] - at[k - 1]) : 0
        }
    }

    private func clearLayers() { layers = []; weights = []; kind = nil; model?.heldWorld = nil }

    #if DEBUG
    /// Debug measurements (-pickerSweep): the fullness moved as the vertical gesture moves it.
    func debugFullness(begin: Bool) { if begin { fullnessLayers() } else { clearLayers() } }
    func debugFullness(_ f: Double) { model?.fullness = f; fullnessWeights(f) }
    #endif

    init() { swipe.onFrame = { [weak self] _ in self?.frame() } }

    var worlds: [WorldID] { WorldID.allCases }
    var index: Int { model.flatMap { worlds.firstIndex(of: $0.worldID) } ?? 0 }
    private var neighbour: Int? { let j = index + (swipe.value > 0 ? 1 : -1); return swipe.value != 0 && worlds.indices.contains(j) ? j : nil }
    /// The world the dots show: the nearer one while the finger is between two.
    var shown: Int { neighbour.map { abs(swipe.value) > 0.5 ? $0 : index } ?? index }

    /// Opening: one soft nudge toward the neighbour and back teaches the sideways swipe (§66), no words.
    func opened() {
        swiped = false; nudged = false; openedAt = Date()
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        let d: Double = worlds.indices.contains(index + 1) ? 1 : -1, P = NativeChoices.Picker.self
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(P.nudgeAfter))
            guard self.model?.picking == true, self.axis == nil else { return }
            self.swipe.go(to: d * P.nudge)
            try? await Task.sleep(for: .seconds(P.nudgeHold))
            guard self.axis == nil, self.swipe.target == d * P.nudge else { return }
            self.swipe.go(to: 0)
        }
    }

    /// A drag on the home: the first move decides; sideways is the world, vertical the fullness (up is fuller).
    func changed(_ t: CGSize) {
        guard let model, model.picking else { return }
        if axis == nil {
            axis = abs(t.width) > abs(t.height) ? .horizontal : .vertical
            fullnessAtStart = model.fullness
            if axis == .vertical { fullnessLayers() }
        }
        if axis == .horizontal {
            var p = -t.width / max(1, size.width)
            if !worlds.indices.contains(index + (p > 0 ? 1 : -1)) { p *= 0.15 }   // no neighbour: a short rubber band
            swipe.hold(at: max(-1, min(1, p)))
            frame()
        } else {
            let raw = fullnessAtStart - Double(t.height / (size.height * NativeChoices.Picker.fullnessSpan))
            model.fullness = min(1, max(0, raw))
            fullnessWeights(model.fullness)
        }
    }

    func ended(_ v: DragGesture.Value) {
        defer { axis = nil }
        guard let model else { return }
        if axis == .vertical {
            clearLayers()
            return
        }
        guard axis == .horizontal else { return }
        let p = swipe.value, flung = -v.predictedEndTranslation.width / max(1, size.width), dir: Double = p > 0 ? 1 : -1
        let goes = worlds.indices.contains(index + Int(dir)) && (abs(p) > 0.35 || abs(flung) > 0.6) && flung * dir > 0
        if UIAccessibility.isReduceMotionEnabled {
            swipe.hold(at: 0); model.previewWorld(model.worldID, t: 0); clearLayers()
            if goes { arrive(index + Int(dir)) }
            return
        }
        swipe.go(to: goes ? dir : 0)
    }

    /// §67: the step button: the next named stop of the world's fullness (wrapping after the last), on the same
    /// still copies as the vertical drag, eased over `stepFor`.
    func stepFullness() {
        guard let model, axis == nil else { return }
        let at = World.stops(model.worldID).map(\.at), f0 = model.fullness
        let next = at.first { $0 > f0 + 0.01 } ?? at[0]
        if UIAccessibility.isReduceMotionEnabled { model.fullness = next; return }
        fullnessLayers()
        Task { @MainActor in
            let n = 30, P = NativeChoices.Picker.self
            for k in 1...n {
                let q = Double(k) / Double(n), e = q * q * (3 - 2 * q)
                let f = f0 + (next - f0) * e
                model.fullness = f; self.fullnessWeights(f)
                try? await Task.sleep(for: .seconds(P.stepFor / Double(n)))
            }
            if self.axis == nil { self.clearLayers() }
        }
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
        if let j = neighbour {
            if kind != .swipe(j) { swipeLayers(j) }
            weights[1] = min(1, abs(swipe.value))
            model.previewWorld(worlds[j], t: abs(swipe.value))
        } else {
            model.previewWorld(model.worldID, t: 0)
            if case .swipe = kind { clearLayers() }
        }
    }

    /// The new world is his (stored at once; the preview already shows it, so nothing jumps). After the first swipe
    /// a smaller vertical nudge (the fullness up and back) teaches the second gesture.
    private func arrive(_ j: Int) {
        model?.adoptWorld(worlds[j])
        clearLayers()
        changedAt = Date()
        let first = !swiped
        swiped = true
        guard first, !nudged, !UIAccessibility.isReduceMotionEnabled else { return }
        nudged = true
        let P = NativeChoices.Picker.self
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(P.nudgeAfter))
            guard let model = self.model, model.picking, self.axis == nil else { return }
            let f0 = model.fullness, d = f0 < 0.5 ? P.nudgeFullness : -P.nudgeFullness
            self.fullnessLayers()
            defer { if self.kind == .fullness, self.axis == nil { self.clearLayers() } }
            for k in 0...24 {   // up and back on one smooth hump (~0.8 s)
                guard self.axis == nil, model.picking else { return }
                model.fullness = f0 + d * sin(Double(k) / 24 * .pi)
                self.fullnessWeights(model.fullness)
                try? await Task.sleep(for: .milliseconds(33))
            }
            model.fullness = f0
        }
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
    @State private var nameOn = false

    var body: some View {
        let S = Tokens.Surfaces.self, P = NativeChoices.Picker.self
        let bottom = -(S.controls.origin?.y ?? 0) - S.ctl.size[1].pt   // the stage controls' line
        ZStack(alignment: .bottom) {
            // The world's name, for a moment after it changes (one short line, no title bar).
            Text(model.worldID.name).modifier(TextRoleModifier(role: Tokens.Text.sectionLabel))
                .foregroundStyle(world.resolve(S.ctl.text!, area: world.palette.fg).color)
                .opacity(nameOn ? 1 : 0)
                .animation(.easeInOut(duration: Tokens.Motion.reducedMotionFade), value: nameOn)
                .task(id: picker.changedAt) {
                    guard picker.changedAt != .distantPast else { return }
                    nameOn = true
                    try? await Task.sleep(for: .seconds(P.nameFor))
                    nameOn = false
                }
            .padding(.bottom, bottom + S.ctl.size[1].pt)
            bar.padding(.bottom, bottom + (S.ctl.size[1].pt - P.dot * 4) / 2)
            HStack {
                stepButton
                Spacer()
            }
            .padding(.horizontal, Tokens.Space.gutter)
            .padding(.bottom, bottom)
            if picker.canConfirm { HStack {
                Spacer()
                Text(String(localized: "picker.done")).modifier(TextRoleModifier(role: Tokens.Text.pieceFull))
                    .foregroundStyle(world.resolve(S.ctlKeyOn.text!, area: world.palette.fg).color)
                    .padding(.horizontal, Tokens.Space.gutter)
                    .frame(height: S.ctl.size[1].pt)
                    .background(Plate(surface: S.ctlKeyOn))
                    .contentShape(Capsule())
                    .pressTap(onDone)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityIdentifier("picker.done")
            }
            .padding(.horizontal, Tokens.Space.gutter)
            .padding(.bottom, bottom)
            .transition(.opacity) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        #if DEBUG
        .onAppear { DevLog.shared.event("picker-bar", ["on": 1]) }
        .onDisappear { DevLog.shared.event("picker-bar", ["on": 0]) }
        #endif
        .onAppear { picker.barShown = true }
        .onDisappear { picker.barShown = false }
    }

    /// §67: the fullness step, quiet clay like the stage's controls; three growing dots, the reached ones lit.
    private var stepButton: some View {
        let S = Tokens.Surfaces.self, at = World.stops(model.worldID).map(\.at)
        let ink = world.resolve(S.ctl.text!, area: world.palette.fg).color
        let reached = at.filter { model.fullness >= $0 - 0.01 }.count
        return HStack(alignment: .bottom, spacing: 3) {
            ForEach(0..<3, id: \.self) { i in
                Circle().fill(ink.opacity(i < max(1, reached * 3 / max(1, at.count)) ? 1 : 0.35))
                    .frame(width: CGFloat(5 + 2 * i), height: CGFloat(5 + 2 * i))
            }
        }
        .frame(width: S.ctl.size[0].pt, height: S.ctl.size[1].pt)
        .background(Plate(surface: S.ctl))
        .contentShape(Circle())
        .pressTap { picker.stepFullness() }
        .accessibilityElement()
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(String(localized: "picker.fullness"))
        .accessibilityValue(Text(World.stopName(model.worldID, model.fullness)))
        .accessibilityIdentifier("picker.step")
    }

    /// The worlds' dots, centred (§66).
    private var bar: some View {
        let S = Tokens.Surfaces.self, P = NativeChoices.Picker.self
        let fg = world.resolve(S.ctlKeyOn.text!, area: world.palette.fg)   // on Tamam's cream ground (legible on any home)
        return HStack(spacing: P.dot) {
            ForEach(picker.worlds.indices, id: \.self) { i in
                Circle().fill(fg.color.opacity(i == picker.shown ? 1 : 0.35)).frame(width: P.dot, height: P.dot)
            }
        }
        .padding(.horizontal, P.dot * 2)
        .frame(height: P.dot * 4)
        .background(Plate(surface: S.ctlKeyOn))
        .accessibilityElement()
        .accessibilityLabel(Text(model.worldID.name))
        .accessibilityValue(Text(World.stopName(model.worldID, model.fullness)))
        .accessibilityIdentifier("picker.name")
        .accessibilityAdjustableAction { d in picker.step(d == .increment ? 1 : -1) }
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

/// One still copy's opacity (the only thing that changes per frame while the picker's gesture runs).
struct StillFade: ViewModifier {
    let picker: WorldPickerState
    let i: Int
    func body(content: Content) -> some View {
        content.opacity(picker.weights.indices.contains(i) ? picker.weights[i] : 0)
    }
}
