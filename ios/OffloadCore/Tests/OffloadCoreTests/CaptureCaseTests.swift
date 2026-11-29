import Foundation
import Testing
@testable import OffloadCore

/// The 24 capture cases (docs/research/capture_test): each case's expected answer and the saved
/// Haiku answer are both translated, decoded strictly and reduced against the same state; then the
/// facts scoring.md scores (kind, day, time, repeat, deadline, measure, which ids changed, ask) are compared.
private let dir = repoRoot.appendingPathComponent("docs/research/capture_test")

private func lines(_ file: String) -> [String: JSONValue] {
    let text = (try? String(contentsOf: dir.appendingPathComponent(file), encoding: .utf8)) ?? ""
    var out: [String: JSONValue] = [:]
    for line in text.split(separator: "\n") {
        guard case .object(let o)? = JSONValue.parse(Data(line.utf8)), case .string(let id)? = o["id"] else { continue }
        out[id] = .object(o)
    }
    return out
}

private let cases = lines("cases.jsonl")
private let outputs = lines("outputs_haiku.jsonl")
private let caseIDs = ["c01", "c02", "c03", "c04", "c05", "c06", "c07", "c08", "c09", "c10", "c11", "c12",
                       "c13", "c14", "c15", "c16", "c17", "c18", "c19", "c20", "c21", "c22", "c23", "c24"]

/// Known differences, from results_haiku.md: c22 created a thing where an ask was expected.
private let knownFailures: Set<String> = ["c22"]

private func field(_ v: JSONValue?, _ k: String) -> JSONValue? {
    if case .object(let o)? = v { return o[k] }
    return nil
}

/// The existing things a case names, filled in with the fake detail its operation needs.
private func existing(_ c: JSONValue, now: Now) -> OffloadState {
    guard case .array(let items)? = field(c, "existing") else { return OffloadState() }
    var s = OffloadState(things: items.compactMap { item in
        guard case .string(let id)? = field(item, "id"), case .string(let title)? = field(item, "title") else { return nil }
        var t = Thing(id: ThingID(id), title: title, when: .day(now.day, part: nil))
        switch id {
        case "p1": t.when = .none; t.deadline = Deadline(day: day("2026-12-04")); t.work = Work(unit: .hours, total: 20)
        case "f1": t.kind = .fixed; t.when = .weekly(.tue, time("10:00")); t.minutes = 110
        default: break
        }
        return t
    })
    s = Reducer.settle(s, now: now)
    return s
}

private func caseNow(_ c: JSONValue) -> Now {
    if case .string(let s)? = field(c, "now"), s.hasPrefix("Pazartesi 30 Kasım") { return now("2026-11-30", "18:10") }
    return saturday
}

/// The scored facts of an outcome, one line per thing touched.
private func facts(_ out: Outcome, before: OffloadState, today: Day) -> [String] {
    let old = Set(before.things.map(\.id))
    var f = out.state.things.compactMap { t -> String? in
        if !old.contains(t.id) {
            let w = t.work.map { "\($0.unit.rawValue):\($0.total):\($0.stepNames.count)" } ?? "-"
            return "add \(t.kind.rawValue) when=\(t.when) deadline=\(t.deadline?.day.iso ?? "-") work=\(w)"
        }
        guard t != before[t.id] else { return nil }
        let share = t.work?.share(on: today).map { "\($0.status.rawValue)/\($0.done)" } ?? "-"
        return "\(t.id) \(t.state.rawValue) when=\(t.when) today=\(share)"
    }
    if case .unclear(_, let choices)? = out.unclear { f.append("unclear \(choices.count)") }
    return f
}

@Test func allTwentyFourCasesAreLoaded() {
    #expect(cases.count == 24)
    #expect(outputs.count == 24)
}

@Test(arguments: caseIDs)
func captureCase(_ id: String) throws {
    let c = try #require(cases[id])
    let n = caseNow(c)
    let state = existing(c, now: n)
    let expected = try HaikuAdapter.translate(try #require(field(c, "expected")))
    let haiku = try HaikuAdapter.translate(try #require(field(outputs[id], "output")))

    let e = Reducer.reduce(state, expected.ops, now: n, source: id)
    let h = Reducer.reduce(state, haiku.ops, now: n, source: id)
    #expect(e.rejected.isEmpty, "expected answer rejected: \(e.rejected)")
    #expect(h.rejected.isEmpty, "Haiku answer rejected: \(h.rejected)")
    #expect(e.say != nil && h.say != nil)
    // Every added thing carries the utterance it came from.
    #expect(h.state.things.filter { state[$0.id] == nil }.allSatisfy { $0.source == id })
    #expect(Reducer.undo(h) == state)

    if id == "c19" {
        // "skip one occurrence of a routine" has no operation yet (routines wait on Eren).
        #expect(expected.unsupported == ["skip"] && haiku.unsupported == ["skip"])
        return
    }
    #expect(expected.unsupported.isEmpty && haiku.unsupported.isEmpty)
    let ef = facts(e, before: state, today: n.day), hf = facts(h, before: state, today: n.day)
    if knownFailures.contains(id) {
        #expect(ef != hf)
    } else {
        #expect(ef == hf)
    }
}

@Test func capturedFactsMatchTheCaseNotes() throws {
    func run(_ id: String) throws -> OffloadState {
        let c = try #require(cases[id])
        let n = caseNow(c)
        let s = existing(c, now: n)
        return Reducer.reduce(s, try HaikuAdapter.translate(try #require(field(outputs[id], "output"))).ops, now: n).state
    }
    #expect(try run("c03").things.last?.deadline == Deadline(day: day("2026-11-29")))
    let proje = try run("c05").things.last!
    #expect(proje.work?.total == 20)
    #expect(proje.work!.shares.reduce(0) { $0 + $1.amount } == 20)
    #expect(try run("c07").things.last?.when == .time(day("2026-11-30"), time("16:00")))
    #expect(try run("c08").things.last?.when == .weekly(.tue, time("10:00")))
    #expect(try run("c10").things.map(\.state) == [.done, .done, .open])
    #expect(try run("c11")["p1"]!.work!.share(on: saturday.day) == Share(day: saturday.day, amount: 1, done: 1, status: .closed))
    #expect(try run("c12")["r1"]!.schedule == .day(day("2026-11-29"), part: nil))
    #expect(try run("c13").things.map(\.state) == [.dropped, .open])
    #expect(try run("c14").things.last?.schedule == .day(day("2026-12-03"), part: nil))
    #expect(try run("c15").things.isEmpty)
    #expect(try run("c18").things.count == 1)
}
