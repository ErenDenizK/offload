import Foundation
import Testing
@testable import OffloadCore

// The Gallery's fake day (design/fixtures/, written by design/fixtures.js from the prototype's own data) decodes
// through the core, and the core says about it what the prototype's own model says (design/fixtures/prototype.json).

private let fixturesDir = repoRoot.appendingPathComponent("design/fixtures")
private func fixtureData(_ name: String) throws -> Data { try Data(contentsOf: fixturesDir.appendingPathComponent(name)) }

private struct FixtureClock: Decodable { var day: Day; var time: ClockTime; var weekday: Weekday }

private struct Says: Decodable {
    struct Group: Decodable { var name: String; var ids: [String] }
    struct WorkSays: Decodable { var id: String; var total: Double; var done: Double; var today: Double; var plan: [String: Double] }
    var thingsToday: Int
    var dense: Bool
    var groups: [Group]
    var deadlines: [String]
    var deadlineItems: [String]
    var passed: [String]
    var undated: [String]
    var undatedTitles: [String]
    /// Undated things the prototype keeps quietly in today as their own row (its `pick`, on a light day only).
    var quietPicks: [String]
    /// "Bekleyenler" as the prototype shows it (on a full day the picks stay in it).
    var waitingStack: [String]
    var waitingTitles: [String]
    var work: WorkSays?
    var fixedPerDay: [String: Int]
}
private struct PrototypeSays: Decodable {
    struct Past: Decodable { var days: Int; var items: Int; var dropped: Int }
    var past: Past
    var fixtures: [String: Says]
    var states: [String: Says]
}
private struct StateSpec: Decodable { var fixture: String; var ops: [Op] }
private struct StatesFile: Decodable { var states: [String: StateSpec] }

private let clock: Now = {
    let c = try! JSONDecoder().decode(FixtureClock.self, from: try! fixtureData("clock.json"))
    return Now(day: c.day, time: c.time)
}()
private let says = try! JSONDecoder().decode(PrototypeSays.self, from: try! fixtureData("prototype.json"))
private func fixture(_ name: String) throws -> OffloadState { try JSONDecoder().decode(OffloadState.self, from: try fixtureData(name + ".json")) }

/// What the core says, in the prototype's terms. Things are named by title (a thing the core adds gets the core's id),
/// deadlines as "day title" sorted (the prototype's sort leaves ties on the same day and time unordered).
private struct CoreSays: Equatable, CustomStringConvertible {
    var thingsToday: Int
    var groups: [String]
    var deadlines: [String]
    var passed: [String]
    var picks: [String]
    var undated: [String]
    var description: String { "today \(thingsToday) groups \(groups) deadlines \(deadlines) passed \(passed) picks \(picks) waiting \(undated)" }

    /// The fixture's quiet picks (the prototype's `pick`, mapped to pickedFor today) that are still undated and picked
    /// for today: their own row in today, not counted in "Bugün N şey sende". The core has no "picked by the bot"
    /// flag, so they are named by the fixture (a thing the user puts on today is counted).
    static func quietPicks(_ s: OffloadState, now: Now, ids: [String]) -> [Thing] {
        s.things.filter { ids.contains($0.id.rawValue) && $0.state == .open && $0.work == nil && $0.deadline == nil && $0.when == .none && $0.pickedFor == now.day }
    }

    /// The state with its quiet picks left undated: what the prototype weighs (it picks only on a light day, after
    /// weighing it). The core weighs a picked thing as on you (docs/native_parity.md §9, gap 1).
    static func unpicked(_ s: OffloadState, now: Now, ids: [String]) -> OffloadState {
        var out = s
        let quiet = Set(quietPicks(s, now: now, ids: ids).map(\.id))
        for i in out.things.indices where quiet.contains(out.things[i].id) { out.things[i].pickedFor = nil }
        return out
    }

    init(_ s: OffloadState, now: Now, picks ids: [String]) {
        // A thing whose deadline passed is in today as a fact (ruling 2); the prototype names a small one "passed".
        let passedThings = s.things.filter { t in
            guard t.state == .open, t.kind == .thing, t.work == nil, t.schedule == .none, let d = t.deadline else { return false }
            if case .passed = Views.deadlineFact(d, now: now) { return true }
            return false
        }
        let quiet = CoreSays.quietPicks(s, now: now, ids: ids)
        // The prototype's sentence counts what is on you; its quiet picks sit in today without counting.
        thingsToday = DayView.things(s, on: now.day, today: now.day).filter { t in !quiet.contains { $0.id == t.id } }.count
        picks = quiet.map(\.title)
        groups = Views.groups(s).map { "\($0.name)·\($0.ids.count)" }
        deadlines = Views.deadlines(s).filter { if case .daysLeft = Views.deadlineFact($0.deadline!, now: now) { true } else { false } }
            .map { "\($0.deadline!.day.iso) \($0.title)" }.sorted()
        passed = passedThings.map(\.id.rawValue)
        undated = Views.waiting(s).map(\.title)
    }

    init(_ p: Says) {
        thingsToday = p.thingsToday
        groups = p.groups.map { "\($0.name)·\($0.ids.count)" }
        deadlines = p.deadlineItems
        passed = p.passed
        picks = p.quietPicks.compactMap { id in p.undated.firstIndex(of: id).map { p.undatedTitles[$0] } }
        undated = p.waitingTitles
    }
}

@Test func clockIsThePrototypesNow() throws {
    let c = try JSONDecoder().decode(FixtureClock.self, from: try fixtureData("clock.json"))
    #expect(clock == now("2026-11-28", "14:20"))
    #expect(c.weekday == clock.day.weekday)
}

@Test(arguments: ["day_light", "day_full", "day_empty"])
func fixtureDecodesThroughTheCoreAndRoundTrips(_ name: String) throws {
    let s = try fixture(name)
    let back = try JSONDecoder().decode(OffloadState.self, from: try JSONEncoder().encode(s))
    #expect(back == s)
    // The fixture is a fixed point of the core's planner: the shares are the prototype's, and settling keeps them.
    #expect(Reducer.settle(s, now: clock) == s)
}

@Test(arguments: ["day_light", "day_full", "day_empty"])
func fixtureSaysWhatThePrototypeSays(_ name: String) throws {
    let s = try fixture(name), p = try #require(says.fixtures[name])
    #expect(CoreSays(s, now: clock, picks: p.quietPicks) == CoreSays(p))
    // The fixtures keep the prototype's ids, so the strip and Bekleyenler match by id and order too.
    #expect(Views.deadlines(s).filter { if case .daysLeft = Views.deadlineFact($0.deadline!, now: clock) { true } else { false } }.map(\.id.rawValue) == p.deadlines)
    #expect(Views.waiting(s).map(\.id.rawValue) == p.waitingStack)
    #expect(CoreSays.quietPicks(s, now: clock, ids: p.quietPicks).map(\.id.rawValue) == p.quietPicks)
    // Group members, not only counts (capture order).
    #expect(Views.groups(s).map { $0.ids.map(\.rawValue) } == p.groups.map(\.ids))
    // A full day is the prototype's "dense" day.
    #expect((DayView.summary(CoreSays.unpicked(s, now: clock, ids: p.quietPicks), on: clock.day, now: clock).weight == .full) == p.dense)
    // Fixed entries, day by day.
    for (iso, n) in p.fixedPerDay {
        #expect(DayView.entries(s, on: day(iso)).filter { $0.kind == .fixed }.count == n, "fixed entries on \(iso)")
    }
}

@Test(arguments: ["day_light", "day_full"])
func theWorkHasThePrototypesHours(_ name: String) throws {
    let s = try fixture(name), p = try #require(says.fixtures[name]?.work)
    let w = try #require(s[ThingID(p.id)]?.work)
    #expect(w.unit == .hours)
    #expect(w.total == p.total && w.done == p.done && w.remaining == p.total - p.done)
    #expect(w.share(on: clock.day)?.amount == p.today)
    let open = Dictionary(uniqueKeysWithValues: w.shares.filter { $0.status == .open }.map { ($0.day.iso, $0.amount) })
    #expect(open == p.plan)
    #expect(w.unplaced(from: clock.day) == 0)
    // The steps work (Fizik lab raporu): two of three steps done, the last one is today's share and names it.
    let fizik = try #require(s["fizik"]?.work)
    #expect(fizik.unit == .steps && fizik.total == 3 && fizik.done == 2)
    #expect(fizik.stepName(on: clock.day) == "Sonuç bölümünü yaz")
}

@Test func thePastIsHistory() throws {
    let s = try fixture("day_light")
    let h = Views.history(s)
    #expect(h.count == says.past.days)
    #expect(h.reduce(0) { $0 + $1.things.count } == says.past.items)
    #expect(h.flatMap(\.things).filter { $0.state == .dropped }.count == says.past.dropped)
    #expect(try fixture("day_empty").things.allSatisfy { $0.kind == .fixed })
}

/// Where the core and the prototype differ by design (docs/native_parity.md §9); every other state must agree exactly.
/// (The steps work cleared of its deadline stays on today, its picked day, since `pickedFor`.) The rest are the quiet
/// picks (§9 gap 1): the prototype picks only on a light day, at every render; the core keeps a stored pickedFor.
private let pickStays = "the light day's picks keep pickedFor today; the prototype drops them back into Bekleyenler once the day is full"
private let knownDifferences: [String: String] = [
    "group.closed.4": pickStays, "group.open.4": pickStays, "group.closed.9": pickStays, "group.open.9": pickStays,
    "strip.many": "the deadlines seam dates the two picks; the prototype then stops picking them, the core keeps pickedFor today (+2 today)",
]

@Test func everyManifestStateAppliesThroughTheCore() throws {
    let file = try JSONDecoder().decode(StatesFile.self, from: try fixtureData("states.json"))
    #expect(file.states.count == says.states.count && file.states.count >= 50)
    var differ: [String: String] = [:]
    for (id, spec) in file.states.sorted(by: { $0.key < $1.key }) {
        let out = Reducer.reduce(try fixture(spec.fixture), spec.ops, now: clock)
        #expect(out.rejected.isEmpty, "\(id): rejected \(out.rejected)")
        #expect(out.applied.count == spec.ops.count, "\(id)")
        let core = CoreSays(out.state, now: clock, picks: try #require(says.fixtures[spec.fixture]).quietPicks), proto = CoreSays(try #require(says.states[id]))
        if core != proto { differ[id] = "core \(core) | prototype \(proto)" }
    }
    #expect(Set(differ.keys) == Set(knownDifferences.keys), "\(differ)")
}
