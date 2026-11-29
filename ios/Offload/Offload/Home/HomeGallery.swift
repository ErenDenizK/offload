#if DEBUG
import SwiftUI
import OffloadCore

/// Home states for the Gallery: every manifest id whose scene is the home, from design/fixtures through the core
/// (Debug/Fixtures.swift), at the state's scroll and strip position.
enum HomeGallery {
    static let ids = ["work.closed", "work.open", "group.closed.2", "group.closed.4", "group.closed.9", "group.open.4", "group.open.9", "home.light", "home.full", "home.full.mid", "home.full.end", "home.light.end", "home.light.scrolled",
                      "home.closedDay", "dayline.open", "row.open", "row.done", "row.waiting", "row.dropped", "share.closed",
                      "strip.end", "strip.many", "strip.none", "strip.one", "strip.pos1", "strip.pos2"]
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
                        pinned: f.view.pop == nil ? nil : f.view.popTarget.map { (source: $0, thing: HomeScreen.thingID($0)) },
                        menuOverride: { c in TempMenus.apply(c, state: id, path: f.view.menuPath ?? []) })
                .frame(width: Gallery.canvas.width, height: Gallery.canvas.height, alignment: .top)
        } else {
            MissingState(id: id)
        }
    }
}

/// A stage state: the home behind (blurred 9.6, saturate .9, veiled .34), the stage look over it.
struct StageState: View {
    let id: String
    var body: some View {
        let S = Tokens.Surfaces.stageVeil
        ZStack {
            if let f = Fixtures.state(id) {
                HomeScreen(data: HomeData(f.state, now: Fixtures.now, display: Fixtures.display(id)), height: Gallery.canvas.height,
                           fixedScroll: CGFloat(f.view.scroll ?? 0), botOpacity: 0)
                    .cssFilters(S.backdrop)
                S.ground!.resolve(Tokens.Palette.fg).color
            }
            StageLook(model: TempStage.model(id), size: Gallery.canvas)
        }
        .frame(width: Gallery.canvas.width, height: Gallery.canvas.height)
    }
}

/// TEMP: the stage goldens' words by hand, until the fixtures carry stage samples (asked of the lead).
enum TempStage {
    static func lyric(_ text: String, caught: [String]) -> Lyric {
        Lyric(text: text, caught: caught.compactMap { text.range(of: $0) })
    }
    static func model(_ id: String) -> StageModel {
        let a = lyric("Ya şimdi, algoritma ödevini bu gece bitirmem lazım, unutmayayım.", caught: ["algoritma ödevini bu gece bitirmem lazım"])
        let b = lyric("Annemi bugün aramam lazım, akşam olmadan.", caught: ["Annemi bugün aramam lazım,"])
        switch id {
        case "stage.listening": return StageModel(phase: .listen, talkLit: true)
        case "stage.speaking": return StageModel(phase: .speak, earlier: [a], current: b, talkLit: true)
        case "stage.thinking":
            return StageModel(phase: .think, earlier: [a, b, lyric("Ha bir de kumandanın pili bitmiş, pil alayım.", caught: ["pili", "bitmiş, pil alayım."]),
                                                     lyric("Çöpü de çıkarmam lazım, kokmaya başladı.", caught: ["Çöpü de çıkarmam lazım,"])],
                              current: lyric("Bir de saç kestirmem lazım bir ara.", caught: ["saç", "kestirmem lazım bir", "ara."]))
        case "stage.ask":
            return StageModel(phase: .ask, botLine: "Saç kestirmek için bir gün koyayım mı?",
                              ask: ["Yarına", "Bir gün seç", "Acelesi yok"].map { MenuItem(label: $0) })
        case "stage.heard":
            return StageModel(phase: .heard, botLine: "Beşini yerleştiriyorum.",
                              heard: [(.okul, "Algoritma ödevi", "bugün"), (.sosyal, "Annemi ara", "bugün"), (.ev, "Pil al", "Ev"),
                                      (.ev, "Çöpü çıkar", "Ev"), (.kendim, "Saç kestir", "Yarın")])
        default:
            return StageModel(phase: .typing, earlier: [a, b], current: Lyric(text: "Ha bir de"), keyLit: true)
        }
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
