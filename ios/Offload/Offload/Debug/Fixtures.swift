#if DEBUG
import Foundation
import OffloadCore

/// The Gallery's data (docs/native_parity.md §4.2, §9): a design/fixtures day decoded as `OffloadState`, the state's
/// ops applied through `Reducer.reduce` at the fixture clock, and the view state of that manifest id.
enum Fixtures {
    struct Clock: Decodable { var day: Day; var time: ClockTime }
    struct View: Decodable {
        var dayOpen: Bool?
        var stripPos: Double?
        var scroll: Double?
        var scene: String?
        var pop: String?
        var popTarget: String?
        var openWork: [String]?
        var openGroups: [String]?
        var menuPath: [String]?
    }
    struct Spec: Decodable { var fixture: String; var ops: [Op]; var view: View }
    struct StatesFile: Decodable { var states: [String: Spec] }

    static func data(_ name: String) -> Data? {
        Bundle.main.url(forResource: "fixture_" + name, withExtension: "json").flatMap { try? Data(contentsOf: $0) }
    }

    static let now: Now = {
        guard let d = data("clock"), let c = try? JSONDecoder().decode(Clock.self, from: d) else { return Now(Date()) }
        return Now(day: c.day, time: c.time)
    }()

    static let states: [String: Spec] = {
        guard let d = data("states"), let f = try? JSONDecoder().decode(StatesFile.self, from: d) else { return [:] }
        return f.states
    }()

    struct Says: Decodable { var sentence: String?; var sub: String?; var picked: [String]? }
    struct PrototypeFile: Decodable { var states: [String: Says] }
    static let says: [String: Says] = {
        guard let d = data("prototype"), let f = try? JSONDecoder().decode(PrototypeFile.self, from: d) else { return [:] }
        return f.states
    }()
    /// The prototype's header words and picks for a state (display samples; the app's own come from the core).
    static func display(_ id: String) -> HomeData.Display {
        let s = says[id]
        var since: [String: String] = [:]
        if let spec = states[id], let d = data("display"),
           let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
           let day = o[spec.fixture.replacingOccurrences(of: "day_", with: "")] as? [String: [String: Any]] {
            for (k, v) in day { if let w = v["since"] as? String { since[k] = w } }
        }
        return HomeData.Display(sentence: s?.sentence, sub: s?.sub, since: since)
    }

    /// The state of one manifest id, through the core. Nil when the id or its fixture is missing.
    static func state(_ id: String) -> (state: OffloadState, view: View)? {
        guard let spec = states[id], let d = data(spec.fixture),
              let s = try? JSONDecoder().decode(OffloadState.self, from: d) else { return nil }
        return (Reducer.reduce(s, spec.ops, now: now).state, spec.view)
    }
}
#endif
