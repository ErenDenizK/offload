#if DEBUG
import SwiftUI

/// The debug Gallery (docs/native_parity.md §4.2): renders the fixed states of design/reference/manifest.json by id in
/// a 390 × 780 pt canvas pinned to the top-left of the screen, with no safe area, so a simulator screenshot can be
/// cropped and compared to the goldens by design/compare.py.
///
/// Open it with a launch argument (no URL scheme needed):
///     xcrun simctl launch booted <bundle id> -gallery <state id>     one state, nothing else on screen
///     xcrun simctl launch booted <bundle id> -gallery index          the list, with the Referans screen
enum Gallery {
    /// The frame the goldens were taken in (tokens.json → frame).
    static let canvas = Tokens.Layout.frame

    /// The light's clock for still Gallery frames (s). The goldens' own light time is not recorded yet; 0 until it is.
    static var lightTime: Double {
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-lightTime"), i + 1 < a.count, let t = Double(a[i + 1]) { return t }
        return 0
    }

    /// The state id passed with `-gallery`, if any.
    static var requested: String? {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-gallery"), i + 1 < args.count else { return nil }
        return args[i + 1]
    }

    /// State id → native surface. Ids follow the manifest; a surface joins this table when its port step lands.
    @MainActor static let states: [(id: String, view: () -> AnyView)] = [
        ("parts.marks", { AnyView(PartsMarks()) }),
        ("parts.leaves", { AnyView(PartsLeaves()) }),
    ] + HomeGallery.states

    @MainActor static func view(for id: String) -> AnyView? { states.first { $0.id == id }?.view() }
}

/// Root of a Gallery launch: one state alone (for capture), or the index.
struct GalleryRoot: View {
    let id: String
    var body: some View {
        if id == "index" {
            GalleryIndex()
        } else if id.hasPrefix("perf.") {
            PerfRun(scenario: String(id.dropFirst(5)))
        } else if id.hasPrefix("motion.") {
            MotionRun(id: String(id.dropFirst(7)))
        } else if id.hasPrefix("app.") {
            AppHomePreview(id: String(id.dropFirst(4)))
        } else {
            GalleryCanvas(id: id)
        }
    }
}

/// One state in the fixed 390 × 780 canvas, nothing else drawn. Placement rule (the capture crops exactly this):
/// centred horizontally, top at the screen's top (no safe area), so x = (screen width − 390) / 2, y = 0.
/// The "settled" marker tells the capture script the first frames are done.
struct GalleryCanvas: View {
    let id: String
    @State private var settled = false
    var body: some View {
        ZStack(alignment: .top) {
            Tokens.Palette.kilDeep.color.ignoresSafeArea()
            Group {
                if let v = Gallery.view(for: id) { v } else { MissingState(id: id) }
            }
            .frame(width: Gallery.canvas.width, height: Gallery.canvas.height, alignment: .topLeading)
            .background(LightView(state: LightState(time: Gallery.lightTime), still: true))
            .clipped()
            .accessibilityIdentifier(settled ? "gallery.settled" : "gallery.loading")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .task { try? await Task.sleep(for: .seconds(1)); settled = true }
    }
}

struct MissingState: View {
    let id: String
    var body: some View {
        Text(verbatim: "\(id): not ported yet")
            .modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
            .foregroundStyle(Tokens.Palette.fg3.color)
            .padding(Tokens.Space.gutter)
    }
}

struct GalleryIndex: View {
    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(Gallery.states, id: \.id) { s in
                        NavigationLink(s.id) { GalleryCanvas(id: s.id) }
                    }
                } header: { Text(verbatim: "Native") }
                Section {
                    ForEach(Gallery.states, id: \.id) { s in
                        NavigationLink(s.id) { ReferenceView(id: s.id) }
                    }
                } header: { Text(verbatim: "Referans") }
            }
            .navigationTitle(Text(verbatim: "Gallery"))
        }
        .preferredColorScheme(.dark)
    }
}

/// The real app's home layout with a fixture's data, on the whole device (safe areas, Dynamic Island, any width):
/// `-gallery app.<manifest id>`. No golden exists; judged by eye across device sizes.
struct AppHomePreview: View {
    let id: String
    var body: some View {
        ZStack {
            LightView(state: LightState(time: Gallery.lightTime), still: true).ignoresSafeArea()
            if let f = Fixtures.state(id) {
                GeometryReader { geo in
                    HomeScreen(data: HomeData(f.state, now: Fixtures.now, display: Fixtures.display(id)), height: geo.size.height)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

/// A motion run (`-gallery motion.<id>`): the start state in the canvas, then at 1 s the trigger, probed for 1.4 s.
/// strip.slide: the full day's strip from position 0 to 1. row.settle: Burs formu from row.open to row.done.
struct MotionRun: View {
    let id: String
    @State private var stripPos: Double = 0
    @State private var stateID: String
    @State private var pop = PopController()
    @State private var open = false
    init(id: String) {
        self.id = id
        let start = ["work.open": "work.closed", "work.close": "work.open", "group.open": "group.closed.2", "group.close": "group.open.4"]
        _stateID = State(initialValue: start[id] ?? (id == "row.settle" || id.hasPrefix("pop.") ? "row.open" : "home.full"))
        _open = State(initialValue: id.hasSuffix(".close"))
    }

    var body: some View {
        ZStack(alignment: .top) {
            Tokens.Palette.kilDeep.color.ignoresSafeArea()
            Group {
                if let f = Fixtures.state(stateID) {
                    if id.hasPrefix("pop.") {
                        HomeWithPop(data: HomeData(f.state, now: Fixtures.now, display: Fixtures.display(stateID)), state: f.state,
                                    height: Gallery.canvas.height, fixedScroll: CGFloat(f.view.scroll ?? 0), controller: pop)
                    } else if id.hasPrefix("work.") || id.hasPrefix("group.") {
                        HomeScreen(data: HomeData(f.state, now: Fixtures.now, display: Fixtures.display(stateID)), height: Gallery.canvas.height,
                                   fixedScroll: CGFloat(f.view.scroll ?? 0),
                                   initialOpenWork: id.hasPrefix("work.") && open, initialOpenGroups: id.hasPrefix("group.") && open ? ["g:Ev"] : [])
                    } else {
                        HomeScreen(data: HomeData(f.state, now: Fixtures.now, display: Fixtures.display(stateID)), height: Gallery.canvas.height,
                                   stripPosition: stripPos, fixedScroll: CGFloat(Fixtures.state(id == "row.settle" ? "row.open" : "home.full")?.view.scroll ?? 0))
                    }
                }
            }
            .frame(width: Gallery.canvas.width, height: Gallery.canvas.height, alignment: .top)
            .background(LightView(state: LightState(time: Gallery.lightTime), still: true))
            .coordinateSpace(.named(motionSpace))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
        .statusBarHidden(true)
        .task {
            if id == "pop.close" {
                try? await Task.sleep(for: .seconds(0.6))
                pop.open(source: "burs", thing: "burs")
            }
            try? await Task.sleep(for: .seconds(1))
            MotionProbe.shared.start(id)
            if id.hasPrefix("work.") || id.hasPrefix("group.") {
                withAnimation(Tokens.Motion.animation(Tokens.Motion.stack)) { open.toggle() }
            } else if id == "pop.open" {
                pop.open(source: "burs", thing: "burs")
            } else if id == "pop.close" {
                pop.close()
            } else if id == "row.settle" {
                withAnimation(Tokens.Motion.animation(Tokens.Motion.settle)) { stateID = "row.done" }
            } else {
                // The recording's start conditions (ios/reports/parity_step6.md): x velocity +140 pt/s means the
                // position moves −140 / pitch cards/s; the 6 ms start delay is the browser's frame phase.
                StripView.nextVelocity = -140
                stripPos = 1
            }
            try? await Task.sleep(for: .seconds(1.4))
            MotionProbe.shared.finish()
        }
    }
}

// MARK: Part sheets (step 1): every area × mark state, and the leaves.

struct PartsMarks: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Space.gutter) {
            ForEach(Tokens.AreaKey.allCases, id: \.self) { area in
                HStack(spacing: Tokens.Space.gutter) {
                    ForEach(MarkLook.allCases, id: \.self) { st in
                        MarkView(area: area, state: st).frame(width: Tokens.Hit.mark.width, height: Tokens.Hit.mark.height)
                    }
                }
            }
        }
        .padding(Tokens.Space.gutter)
    }
}

struct PartsLeaves: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Space.gutter) {
            ForEach(Tokens.AreaKey.allCases, id: \.self) { area in
                HStack(spacing: Tokens.Space.gutter) {
                    LeafView(area: area, weekday: "Cum", day: "4")
                    LeafView(area: area, weekday: "Cum", day: "4", small: true)
                    Plate(surface: Tokens.Surfaces.stripCard, area: Tokens.areaColor(area))
                        .frame(width: Tokens.Hit.stripCard.width / 2, height: Tokens.Leaf.size.height)
                }
            }
        }
        .padding(Tokens.Space.gutter)
    }
}
#endif
