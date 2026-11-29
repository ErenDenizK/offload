#if DEBUG
import SwiftUI
import OffloadCore

/// Home states for the Gallery: every manifest id whose scene is the home, from design/fixtures through the core
/// (Debug/Fixtures.swift), at the state's scroll and strip position.
enum HomeGallery {
    static let ids = ["home.light", "home.full", "home.full.mid", "home.full.end", "home.light.end", "home.light.scrolled",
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
                        pinned: f.view.pop == nil ? nil : f.view.popTarget.map { (source: $0, thing: HomeScreen.thingID($0)) })
                .frame(width: Gallery.canvas.width, height: Gallery.canvas.height, alignment: .top)
        } else {
            MissingState(id: id)
        }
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
