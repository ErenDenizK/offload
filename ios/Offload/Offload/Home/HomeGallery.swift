#if DEBUG
import SwiftUI
import OffloadCore

/// Home states for the Gallery: every manifest id whose scene is the home, from design/fixtures through the core
/// (Debug/Fixtures.swift), at the state's scroll and strip position.
enum HomeGallery {
    static let ids = ["work.closed", "work.open", "group.closed.2", "group.closed.4", "group.closed.9", "group.open.4", "group.open.9", "home.light", "home.full", "home.full.mid", "home.full.end", "home.light.end", "home.light.scrolled",
                      "home.closedDay", "dayline.open", "row.open", "row.done", "row.waiting", "row.dropped", "share.closed",
                      "strip.end", "strip.many", "strip.none", "strip.one", "strip.pos1", "strip.pos2", "overview", "past"]
    static let popIDs = ["pop.thing", "pop.share", "pop.strip", "pop.done", "pop.waiting", "pop.steps", "pop.closedShare",
                         "menu.notToday", "menu.pickDay", "menu.whole", "menu.less"]
    static let stageIDs = ["stage.listening", "stage.speaking", "stage.thinking", "stage.ask", "stage.heard", "stage.typing"]
    @MainActor static let states: [(id: String, view: () -> AnyView)] = (ids + popIDs).map { id in (id, { AnyView(HomeState(id: id)) }) }
        + stageIDs.map { id in (id, { AnyView(StageState(id: id)) }) }
}

struct HomeState: View {
    let id: String
    var body: some View {
        if let f = Fixtures.state(id) {
            HomeWithPop(data: HomeData(f.state, now: Fixtures.now, display: Fixtures.display(id)), state: f.state, height: Gallery.canvas.height,
                        stripPosition: f.view.stripPos ?? 0, fixedScroll: CGFloat(f.view.scroll ?? 0),
                        openWork: !(f.view.openWork ?? []).isEmpty,
                        openGroups: Set((f.view.openGroups ?? []).map { $0.replacingOccurrences(of: "stack:", with: "") }),
                        dayOpen: f.view.dayOpen ?? false,
                        showOverview: f.view.pop == "due", showPast: f.view.pop == "past",
                        pinned: f.view.pop == nil || f.view.pop == "due" || f.view.pop == "past" ? nil : f.view.popTarget.map { (source: $0, thing: HomeScreen.thingID($0)) },
                        menuOverride: { c in TempMenus.apply(c, state: id, path: f.view.menuPath ?? []) })
                .frame(width: Gallery.canvas.width, height: Gallery.canvas.height, alignment: .top)
        } else {
            MissingState(id: id)
        }
    }
}

/// A stage state: the home behind (blurred 9.6, saturate .9, veiled .34), the stage look over it.
struct StageState: View {
    @Environment(\.world) private var world
    let id: String
    var body: some View {
        let S = Tokens.Surfaces.stageVeil
        ZStack {
            if let f = Fixtures.state(id) {
                HomeScreen(data: HomeData(f.state, now: Fixtures.now, display: Fixtures.display(id)), height: Gallery.canvas.height,
                           fixedScroll: CGFloat(f.view.scroll ?? 0), botOpacity: 0)
                    .cssFilters(S.backdrop)
                world.resolve(S.ground!, area: world.palette.fg).color
            }
            StageLook(model: StageFixture.model(id), size: Gallery.canvas)
        }
        .frame(width: Gallery.canvas.width, height: Gallery.canvas.height)
    }
}

/// The stage goldens' words from design/fixtures/stage.json (states keyed by manifest id): lyric lines with word
/// boundaries and caught blocks (word indices a…b, inclusive), the hint, the bot's line, the ask, the heard rows.
enum StageFixture {
    struct Block: Decodable { var a: Int; var b: Int; var area: String? }
    struct Line: Decodable { var text: String; var words: [String]; var shownWords: Int?; var blocks: [Block]; var caught: [Bool]; var current: Bool; var opacity: Double? }
    struct LyricBox: Decodable { var lines: [Line]; var gone: Bool?; var dim: Bool? }
    struct Choice: Decodable { var label: String; var next: [Choice]? }
    struct Ask: Decodable { var question: String; var choices: [Choice] }
    struct Row: Decodable { var area: String; var title: String; var `where`: String }
    struct Heard: Decodable { var line: String?; var rows: [Row] }
    struct State: Decodable { var phase: String?; var lyric: LyricBox?; var ask: Ask?; var heard: Heard? }
    struct File: Decodable { var states: [String: State] }

    static let states: [String: State] = {
        guard let d = Fixtures.data("stage"), let f = try? JSONDecoder().decode(File.self, from: d) else { return [:] }
        return f.states
    }()

    /// A line as the page showed it: the words arrived so far, the caught blocks drawn.
    static func lyric(_ l: Line) -> Lyric {
        let shown = Array(l.words.prefix(l.shownWords ?? l.words.count))
        let text = shown.joined(separator: " ")
        var starts: [String.Index] = [], i = text.startIndex
        for w in shown { starts.append(i); i = text.index(i, offsetBy: w.count); if i < text.endIndex { i = text.index(after: i) } }
        var caught: [Range<String.Index>] = []
        for (k, bl) in l.blocks.enumerated() where k < l.caught.count && l.caught[k] && bl.a < shown.count {
            let last = min(bl.b, shown.count - 1)
            caught.append(starts[bl.a]..<text.index(starts[last], offsetBy: shown[last].count))
        }
        return Lyric(text: text, caught: caught, opacity: l.opacity)
    }

    static func model(_ id: String) -> StageModel {
        guard let st = states[id] else { return StageModel(phase: .listen) }
        let lines = st.lyric.flatMap { $0.gone == true ? nil : $0.lines } ?? []
        let earlier = lines.filter { !$0.current }.map(lyric), current = lines.first(where: \.current).map(lyric)
        func item(_ c: Choice) -> MenuItem { MenuItem(label: c.label, sub: (c.next ?? []).map(item)) }
        let area = { (s: String) in Tokens.AreaKey(rawValue: s) ?? .kendim }
        switch st.phase ?? "" {
        case "listen": return StageModel(phase: .listen, talkLit: true)
        case "speak": return StageModel(phase: .speak, earlier: earlier, current: current, talkLit: true)
        case "type": return StageModel(phase: .typing, earlier: earlier, current: current, keyLit: true)
        default: break
        }
        if let ask = st.ask {
            return StageModel(phase: .ask, botLine: ask.question, ask: ask.choices.map(item))
        }
        if let h = st.heard {
            return StageModel(phase: .heard, botLine: h.line, heard: h.rows.map { (area($0.area), $0.title, $0.where) })
        }
        return StageModel(phase: .think, earlier: earlier, current: current, dim: st.lyric?.dim == true)
    }
}

/// The Gallery opens a state's sub-menu path (states.json `menuPath`, by label) on the kit's own menu.
enum TempMenus {
    static func apply(_ c: PopContent, state: String, path: [String]) -> PopContent {
        var c = c
        // The prototype writes the path without the ellipsis ("Daha az", "Bütün iş"); match on the label's start.
        var parts = c.menu, out: [String] = []
        for step in path {
            guard let m = parts.first(where: { $0.label.hasPrefix(step) }) else { break }
            out.append(m.label); parts = m.sub
        }
        c.openPath = out
        return c
    }
}

/// The manifest's measured rects (pt, in the 390 × 780 frame).
enum ReferenceManifest {
    nonisolated(unsafe) static let json: [String: Any] = {
        guard let url = Bundle.main.url(forResource: "reference_manifest", withExtension: "json"),
              let d = try? Data(contentsOf: url), let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return [:] }
        return o
    }()
}
#endif
