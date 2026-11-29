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
    var undated: [String]
    var description: String { "today \(thingsToday) groups \(groups) deadlines \(deadlines) passed \(passed) undated \(undated)" }

    init(_ s: OffloadState, now: Now) {
        let today = DayView.things(s, on: now.day)
        // A small thing whose deadline passed, with no day of its own: the prototype counts it as today's ("passed").
        let passedThings = s.things.filter { t in
            guard t.state == .open, t.kind == .thing, t.work == nil, t.when == .none, let d = t.deadline else { return false }
            if case .passed = Views.deadlineFact(d, now: now) { return true }
            return false
        }
        thingsToday = today.count + passedThings.filter { p in !today.contains { $0.id == p.id } }.count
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
        undated = p.undatedTitles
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
    #expect(CoreSays(s, now: clock) == CoreSays(p))
    // The fixtures keep the prototype's ids, so the strip and Bekleyenler match by id and order too.
    #expect(Views.deadlines(s).filter { if case .daysLeft = Views.deadlineFact($0.deadline!, now: clock) { true } else { false } }.map(\.id.rawValue) == p.deadlines)
    #expect(Views.waiting(s).map(\.id.rawValue) == p.undated)
    // Group members, not only counts (capture order).
    #expect(Views.groups(s).map { $0.ids.map(\.rawValue) } == p.groups.map(\.ids))
    // A full day is the prototype's "dense" day.
    #expect((DayView.summary(s, on: clock.day, now: clock).weight == .full) == p.dense)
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
private let knownDifferences: [String: String] = [
    // _deadlines(0) clears the steps work's deadline. The prototype keeps it on today (plan 0); in the core a work
    // has no day, so a work without a deadline is not planned and today's share goes.
    "strip.none": "a steps work without a deadline has no share today",
]

@Test func everyManifestStateAppliesThroughTheCore() throws {
    let file = try JSONDecoder().decode(StatesFile.self, from: try fixtureData("states.json"))
    #expect(file.states.count == says.states.count && file.states.count >= 50)
    var differ: [String: String] = [:]
    for (id, spec) in file.states.sorted(by: { $0.key < $1.key }) {
        let out = Reducer.reduce(try fixture(spec.fixture), spec.ops, now: clock)
        #expect(out.rejected.isEmpty, "\(id): rejected \(out.rejected)")
        #expect(out.applied.count == spec.ops.count, "\(id)")
        let core = CoreSays(out.state, now: clock), proto = CoreSays(try #require(says.states[id]))
        if core != proto { differ[id] = "core \(core) | prototype \(proto)" }
    }
    #expect(Set(differ.keys) == Set(knownDifferences.keys), "\(differ)")
}
