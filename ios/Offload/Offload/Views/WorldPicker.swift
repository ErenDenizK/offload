import SwiftUI

/// The world picker (§63, T86; his sketch docs/eren/img/T86_world_picker_sketch.jpg; board round 2, step 5): a
/// full-screen editor like the phone's wallpaper editor. His real home fills the screen, slightly smaller, as an
/// object with softly lit edges; a horizontal swipe changes the world and the finger drives the cross-fade (contents
/// stay, only palette, texture and light change); a dots pill names the place; the fullness slider stands vertical
/// above the bot (a developer switch shows the horizontal one from the pill instead). The world name at the top,
/// "Tamam" at the top right. One component: settings opens it now, onboarding later.
/// Feeling: trying a room on, with the things already in it.
struct WorldPicker: View {
    var onDone: () -> Void = {}
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// His choice so far; nil until he touches something (the model's world is shown from the first frame).
    @State private var chosenIndex: Int?
    @State private var chosenFullness: Double?
    private var index: Int { chosenIndex ?? worlds.firstIndex(of: model.worldID) ?? 0 }
    private var fullness: Double {
        get { chosenFullness ?? model.fullness }
        nonmutating set { chosenFullness = newValue }
    }
    /// The swipe's progress toward the next world (+1) or the previous one (−1), on the change of world's spring.
    @State private var swipe = SpringDriver(Spring(mass: 1, stiffness: AppModel.worldSpring, damping: 2 * AppModel.worldSpring.squareRoot()), value: 0)
    @State private var width: CGFloat = 1
    @State private var sliderOpen = false

    /// The home as an object: its scale on the screen and its corner (the phone's own corner, scaled).
    static let scale: CGFloat = 0.92
    static let corner: CGFloat = 55
    /// Developer switch (Settings › Geliştirici): the horizontal slider from the pill instead of the vertical one.
    static var horizontalSlider: Bool {
        get { UserDefaults.standard.bool(forKey: "worldPicker.horizontalSlider") }
        set { UserDefaults.standard.set(newValue, forKey: "worldPicker.horizontalSlider") }
    }

    private var worlds: [WorldID] { WorldID.allCases }

    /// The world shown now: the current one mixed toward its neighbour by the swipe.
    private var shown: (world: World, fade: WorldFade?) {
        let a = World.world(worlds[index], fullness: fullness), p = swipe.value
        let j = index + (p > 0 ? 1 : -1)
        guard p != 0, worlds.indices.contains(j) else { return (a, nil) }
        let b = World.world(worlds[j], fullness: fullness), t = min(1, abs(p))
        return (World.mix(a, b, t), WorldFade(from: a, to: b, t: t))
    }

    /// The name at the top: the nearer world's.
    private var nameShown: WorldID {
        let p = swipe.value, j = index + (p > 0 ? 1 : -1)
        return abs(p) > 0.5 && worlds.indices.contains(j) ? worlds[j] : worlds[index]
    }

    var body: some View {
        let look = shown
        GeometryReader { geo in
            ZStack {
                look.world.room.deep.color.ignoresSafeArea()
                home(geo.size)
                    .environment(\.world, look.world)
                    .environment(\.worldFade, look.fade)
                    .scaleEffect(Self.scale)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                controls(geo.size)
            }
            .onAppear { width = geo.size.width }
        }
        .contentShape(Rectangle())
        .highPriorityGesture(swipeGesture)
        .environment(\.world, look.world)
        .onChange(of: swipe.value) { settleIfArrived() }
    }

    // MARK: The home as an object

    private func home(_ size: CGSize) -> some View {
        let shape = RoundedRectangle(cornerRadius: Self.corner, style: .continuous)
        return ZStack {
            LightView(still: reduceMotion, quality: QualityGovernor.shared.level)
            HomeScreen(data: HomeData(model.session.state, now: model.now), height: size.height, fixedScroll: 0)
        }
        .frame(width: size.width, height: size.height)
        .clipShape(shape)
        // The lit, bevelled edge: light from above on the rim, a soft shade below it; flat in the plane (§58).
        .overlay {
            shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.32), .white.opacity(0.06), .black.opacity(0.25)],
                                              startPoint: .top, endPoint: .bottom), lineWidth: 1.5)
        }
        .overlay {
            shape.inset(by: 1.5).strokeBorder(.white.opacity(0.07), lineWidth: 6).blur(radius: 4).clipShape(shape)
        }
        .shadow(color: .black.opacity(0.45), radius: 24, y: 10)
        .ignoresSafeArea()
    }

    // MARK: Controls

    private func controls(_ size: CGSize) -> some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button(String(localized: "picker.done")) { commit() }
                    .accessibilityIdentifier("picker.done")
                    .font(.body.weight(.semibold))
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: Capsule())
            }
            .overlay {
                Text(nameShown.name).font(.headline).accessibilityIdentifier("picker.name")
                    .contentTransition(.opacity)
                    .animation(.easeInOut(duration: 0.2), value: nameShown)
            }
            .padding(.horizontal, Tokens.Space.gutter)
            Spacer()
            if Self.horizontalSlider && sliderOpen {
                horizontalSlider.padding(.horizontal, 48).padding(.bottom, 12).transition(.opacity)
            }
            pill
                .padding(.bottom, 8)
        }
        .overlay(alignment: .bottomTrailing) {
            if !Self.horizontalSlider {
                // Vertical, above the bot (the board's default: a horizontal slider would fight the world swipe).
                verticalSlider
                    .padding(.trailing, BotView.rightGap + (BotView.diameter - 44) / 2)
                    .padding(.bottom, BotView.bottomGap + BotView.diameter + 24)
            }
        }
        .foregroundStyle(.white)
    }

    private var pill: some View {
        HStack(spacing: 8) {
            ForEach(worlds.indices, id: \.self) { i in
                Circle().fill(.white.opacity(i == (worlds.firstIndex(of: nameShown) ?? index) ? 0.95 : 0.35))
                    .frame(width: 7, height: 7)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(.ultraThinMaterial, in: Capsule())
        .contentShape(Capsule())
        .onTapGesture { if Self.horizontalSlider { withAnimation(Anim.spring(Tokens.Motion.quick)) { sliderOpen.toggle() } } }
        .accessibilityElement()
        .accessibilityLabel(Text(nameShown.name))
        .accessibilityAdjustableAction { d in
            switch d {
            case .increment: go(+1)
            case .decrement: go(-1)
            @unknown default: break
            }
        }
    }

    private var verticalSlider: some View {
        let h: CGFloat = 180, w: CGFloat = 44
        return ZStack(alignment: .bottom) {
            Capsule().fill(.ultraThinMaterial).frame(width: w, height: h)
            Capsule().fill(.white.opacity(0.55)).frame(width: 6, height: max(6, (h - 20) * fullness + 6)).padding(.bottom, 10)
        }
        .frame(width: w, height: h)
        .contentShape(Capsule())
        .gesture(DragGesture(minimumDistance: 0).onChanged { v in
            fullness = min(1, max(0, 1 - (v.location.y - 10) / (h - 20)))
        })
        .accessibilityElement()
        .accessibilityLabel(String(localized: "picker.fullness"))
        .accessibilityValue(Text(World.stopName(worlds[index], fullness)))
        .accessibilityAdjustableAction { d in fullness = min(1, max(0, fullness + (d == .increment ? 0.1 : -0.1))) }
    }

    private var horizontalSlider: some View {
        Slider(value: Binding(get: { fullness }, set: { fullness = $0 }), in: 0...1)
            .padding(.horizontal, 16).padding(.vertical, 6)
            .background(.ultraThinMaterial, in: Capsule())
            .accessibilityLabel(String(localized: "picker.fullness"))
    }

    // MARK: The swipe

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 12)
            .onChanged { v in
                guard abs(v.translation.width) > abs(v.translation.height) else { return }
                var p = -v.translation.width / max(1, width)
                if !worlds.indices.contains(index + (p > 0 ? 1 : -1)) { p *= 0.15 }   // no neighbour: a rubber band
                swipe.hold(at: max(-1, min(1, p)))
            }
            .onEnded { v in
                let p = swipe.value, flung = -v.predictedEndTranslation.width / max(1, width)
                let dir: Double = p > 0 ? 1 : -1
                let goes = worlds.indices.contains(index + Int(dir)) && (abs(p) > 0.35 || abs(flung) > 0.6) && flung * dir > 0
                if reduceMotion { if goes { chosenIndex = index + Int(dir) }; swipe.hold(at: 0); return }
                swipe.go(to: goes ? dir : 0)
            }
    }

    private func go(_ d: Int) {
        guard worlds.indices.contains(index + d) else { return }
        if reduceMotion { chosenIndex = index + d; return }
        swipe.go(to: Double(d))
    }

    /// The swipe has arrived on a neighbour: it becomes the current world, the progress starts again from 0.
    private func settleIfArrived() {
        let t = swipe.target
        // Only a release toward a neighbour targets ±1; a finger's hold targets where it is.
        guard abs(t) == 1, abs(swipe.value - t) < 0.001, abs(swipe.velocity) < 0.01 else { return }
        chosenIndex = index + Int(t)
        swipe.hold(at: 0)
    }

    /// Tamam: the choice is kept (AppModel stores it and changes the app's world on its own spring).
    private func commit() {
        model.worldID = worlds[index]
        model.fullness = fullness
        onDone()
    }
}
