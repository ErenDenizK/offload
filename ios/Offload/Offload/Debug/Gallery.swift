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

    /// The world a Gallery launch shows (`-world stone|water`, `-worldFullness 0…1`); today's stone(0) by default, so
    /// every golden is unchanged.
    /// Launch arguments only, never the stored choice: a world left over from an app run must not move a golden.
    static var world: World {
        let a = ProcessInfo.processInfo.arguments
        func arg(_ k: String) -> String? { a.firstIndex(of: k).flatMap { a.indices.contains($0 + 1) ? a[$0 + 1] : nil } }
        return World.world(arg("-world").flatMap(WorldID.init(rawValue:)) ?? .stone, fullness: arg("-worldFullness").flatMap(Double.init) ?? 0)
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
        ("parts.signs", { AnyView(PartsSigns()) }),
        // The light alone in the canvas (ios/scripts/light_parity.py: the frame against the GLSL at a pinned uT).
        ("light.only", { AnyView(Color.clear) }),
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
            let _ = SpringDriver.fixedStep = !ProcessInfo.processInfo.arguments.contains("-motionWall")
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
    @Environment(\.world) private var world
    let id: String
    @State private var settled = false
    var body: some View {
        ZStack(alignment: .top) {
            world.room.deep.color.ignoresSafeArea()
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
    @Environment(\.world) private var world
    let id: String
    var body: some View {
        Text(verbatim: "\(id): not ported yet")
            .modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
            .foregroundStyle(world.palette.fg3.color)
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
    @Environment(\.world) private var world
    let id: String
    /// Pop runs: id → (fixture, source key, thing). pop.* is the recorded row pop; popdl.* opens a strip card.
    static let pops: [String: (state: String, source: String, thing: String)] = [
        "pop.open": ("row.open", "burs", "burs"), "pop.close": ("row.open", "burs", "burs"),
        "popdl.open": ("home.full", "dl:calc", "calc"), "popdl.close": ("home.full", "dl:calc", "calc"),
        // A group piece (Ev open, its second-row piece) and the open work's share row.
        "poppiece.open": ("group.open.4", "n1", "n1"), "poppiece.close": ("group.open.4", "n1", "n1"),
        "popshare.open": ("work.open", "share:donem", "donem"), "popshare.close": ("work.open", "share:donem", "donem"),
    ]
    /// Overview runs: the strip's plate → the overview card and back (HomeWithPop's sheet, driven by its own controls).
    static let sheets = ["overview.open", "overview.close"]
    /// Flip runs (group.flip, dayline.flip): the second toggle comes at 40 % of the stack spring's settling time
    /// (`-flipAt f` for another share, e.g. 0.05 to catch pieces still waiting for their stagger).
    static let flipAt: Double = {
        let a = ProcessInfo.processInfo.arguments
        let f = a.firstIndex(of: "-flipAt").flatMap { $0 + 1 < a.count ? Double(a[$0 + 1]) : nil } ?? 0.4
        return f * Tokens.Motion.stack.settlingDuration
    }()
    private var popRun: (state: String, source: String, thing: String)? { Self.pops[id] }
    @State private var stripPos: Double = 0
    @State private var stateID: String
    @State private var pop = PopController()
    @State private var open = false
    @State private var sheetOpen: Bool?
    @State private var sheet = SpringDriver(Tokens.Motion.pop, value: 0)
    init(id: String) {
        self.id = id
        let start = ["work.open": "work.closed", "work.close": "work.open", "group.open": "group.open.4", "group.close": "group.open.4",
                     "dayline.open": "home.full", "dayline.close": "home.full", "group.flip": "group.open.4", "dayline.flip": "home.full"]
        _stateID = State(initialValue: start[id] ?? Self.pops[id]?.state ?? (id == "row.settle" ? "row.open" : "home.full"))
        _open = State(initialValue: id.hasSuffix(".close"))
    }

    var body: some View {
        ZStack(alignment: .top) {
            world.room.deep.color.ignoresSafeArea()
            Group {
                if let f = Fixtures.state(stateID) {
                    if Self.sheets.contains(id) {
                        HomeWithPop(data: HomeData(f.state, now: Fixtures.now, display: Fixtures.display(stateID)), state: f.state,
                                    height: Gallery.canvas.height, fixedScroll: CGFloat(f.view.scroll ?? 0), overviewCommand: sheetOpen, sheetDriver: sheet)
                    } else if popRun != nil {
                        HomeWithPop(data: HomeData(f.state, now: Fixtures.now, display: Fixtures.display(stateID)), state: f.state,
                                    height: Gallery.canvas.height, fixedScroll: CGFloat(f.view.scroll ?? 0),
                                    openWork: id.hasPrefix("popshare."), openGroups: id.hasPrefix("poppiece.") ? ["g:Ev"] : [], controller: pop)
                    } else if id.hasPrefix("work.") || id.hasPrefix("group.") || id.hasPrefix("dayline.") {
                        HomeScreen(data: HomeData(f.state, now: Fixtures.now, display: Fixtures.display(stateID)), height: Gallery.canvas.height,
                                   fixedScroll: CGFloat(f.view.scroll ?? 0),
                                   initialOpenWork: id.hasPrefix("work.") && open, initialOpenGroups: id.hasPrefix("group.") && open ? ["g:Ev"] : [],
                                   initialDayOpen: id.hasPrefix("dayline.") && open)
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
            if id == "overview.close" {
                try? await Task.sleep(for: .seconds(0.4))
                sheetOpen = true
            }
            if let r = popRun, id.hasSuffix(".close") {
                try? await Task.sleep(for: .seconds(0.6))
                pop.open(source: r.source, thing: r.thing)
            }
            try? await Task.sleep(for: .seconds(1))
            MotionProbe.shared.start(id)
            if id.hasPrefix("work.") || id.hasPrefix("group.") || id.hasPrefix("dayline.") {
                withAnimation(Anim.spring(Tokens.Motion.stack)) { open.toggle() }
                if id.hasSuffix(".flip") {
                    // A mid-flight reversal: open, then close at 40 % of the stack flight (its settling time).
                    try? await Task.sleep(for: .seconds(Self.flipAt * Anim.timeScale))
                    MotionProbe.shared.log("flip", .zero)
                    withAnimation(Anim.spring(Tokens.Motion.stack)) { open.toggle() }
                }
            } else if Self.sheets.contains(id) {
                sheetOpen = id == "overview.open"
            } else if let r = popRun {
                if id.hasSuffix(".open") { pop.open(source: r.source, thing: r.thing) } else { pop.close() }
            } else if id == "row.settle" {
                withAnimation(Anim.spring(Tokens.Motion.settle)) { stateID = "row.done" }
            } else {
                // The recording's start conditions (ios/reports/parity_step6.md): x velocity +140 pt/s means the
                // position moves −140 / pitch cards/s; the 6 ms start delay is the browser's frame phase.
                StripView.nextVelocity = -140
                stripPos = 1
            }
            try? await Task.sleep(for: .seconds(1.4 * Anim.timeScale))   // a slowed run (-slowMotion k) takes k times longer
            // A pop over a heavy home (an open group, the open work) may draw fewer frames in 1.4 s than its flight
            // needs on a loaded simulator: wait until its spring rests (at most 6 s more).
            for _ in 0..<60 where (popRun != nil && (pop.p.value != pop.p.target || pop.p.velocity != 0))
                || (Self.sheets.contains(id) && (sheet.value != sheet.target || sheet.velocity != 0)) {
                try? await Task.sleep(for: .seconds(0.1))
            }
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
    @Environment(\.world) private var world
    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Space.gutter) {
            ForEach(Tokens.AreaKey.allCases, id: \.self) { area in
                HStack(spacing: Tokens.Space.gutter) {
                    LeafView(area: area, weekday: "Cum", day: "4")
                    LeafView(area: area, weekday: "Cum", day: "4", small: true)
                    Plate(surface: Tokens.Surfaces.stripCard, area: world.marks[area])
                        .frame(width: Tokens.Hit.stripCard.width / 2, height: Tokens.Leaf.size.height)
                }
            }
        }
        .padding(Tokens.Space.gutter)
    }
}
#endif

/// Closed stacks with one, two and three piles in their signs (T80 #3: Eren's two-pile sign against the others).
struct PartsSigns: View {
    var body: some View {
        VStack(spacing: 18) {
            GroupView(group: GroupModel(id: "s1", name: "Tek", areas: [.ev], count: 1))
            GroupView(group: GroupModel(id: "s2", name: "İki", areas: [.okul, .sosyal], count: 2))
            GroupView(group: GroupModel(id: "s3", name: "Üç", areas: [.`is`, .kendim, .resmi], count: 3))
            GroupView(group: GroupModel(id: "s4", name: "İki, aynı alan", areas: [.ev, .ev], count: 2))
        }
        .padding(.horizontal, Tokens.Space.gutter)
        .padding(.top, 80)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}
