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
    @MainActor static let states: [(id: String, view: () -> AnyView)] = (ids + popIDs).map { id in (id, { AnyView(HomeState(id: id)) }) }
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

/// TEMP: the goldens' menus by hand (the pop study Eren approved), only until the kit's `Home.choices` returns
/// the full menus with sub-menus and ops. Labels only: no outcome is sent from these.
enum TempMenus {
    static func apply(_ c: PopContent, state: String, path: [String]) -> PopContent {
        var c = c
        let notToday = MenuItem(label: "Bugün değil", sub: [MenuItem(label: "Yarına"),
            MenuItem(label: "Bir gün seç", sub: ["Pazartesi", "Salı", "Çarşamba", "Perşembe"].map { MenuItem(label: $0) }),
            MenuItem(label: "Sonra")])
        switch c.head.id {
        case "burs": c.menu = ["Bitti", "Yeni tarih", "Tarihsiz kalsın", "Bırak"].map { MenuItem(label: $0) }
        case "share:donem":
            c.menu = [MenuItem(label: "Bitti"),
                      MenuItem(label: "Daha az yaptım…", sub: ["Yarım saat", "1 saat", "2 saat"].map { MenuItem(label: $0) }),
                      MenuItem(label: "Bugün değil"),
                      MenuItem(label: "Bütün iş…", sub: ["Hepsi bitti", "Bırak"].map { MenuItem(label: $0) })]
        case "kira": c.menu = ["Bitti", "Bugüne al", "Bırak"].map { MenuItem(label: $0) }
        case "staj": c.menu = [MenuItem(label: "Bitti"), notToday, MenuItem(label: "Bırak")]
        default: break
        }
        let map = ["Daha az": "Daha az yaptım…", "Bütün iş": "Bütün iş…"]
        c.openPath = path.map { map[$0] ?? $0 }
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
