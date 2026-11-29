import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

/// The 24 capture cases, converted to the new schema (Fixtures/capture_cases_v2.jsonl, from
/// docs/research/capture_test with the same rules as OffloadCore's HaikuAdapter). Each saved Haiku
/// answer is wrapped in a Messages API response, parsed by the Interpreter, reduced by the core and
/// compared on the scored facts with the expected answer.
private struct Case {
    var id: String
    var now: Now
    var existing: OffloadState
    var expected: String
    var haiku: String
    var unsupported: [String]
}

private func load() -> [Case] {
    let text = (try? String(contentsOf: fixtures.appendingPathComponent("capture_cases_v2.jsonl"), encoding: .utf8)) ?? ""
    return text.split(separator: "\n").compactMap { line in
        guard case .object(let o)? = JSONValue.parse(Data(line.utf8)), case .string(let id)? = o["id"] else { return nil }
        let n: Now = { if case .string(let s)? = o["now"], s.hasPrefix("Pazartesi 30 Kasım") { return now("2026-11-30", "18:10") }; return saturday }()
        var unsupported: [String] = []
        if case .array(let u)? = o["unsupported"] { for case .string(let s) in u { unsupported.append(s) } }
        return Case(id: id, now: n, existing: existing(o["existing"], now: n),
                    expected: String(data: Interpreter.encode(o["expected"]!), encoding: .utf8)!,
                    haiku: String(data: Interpreter.encode(o["haiku"]!), encoding: .utf8)!, unsupported: unsupported)
    }
}

/// The existing things a case names, with the fake detail its operation needs (as in OffloadCore's test).
private func existing(_ v: JSONValue?, now: Now) -> OffloadState {
    guard case .array(let items)? = v else { return OffloadState() }
    let things = items.compactMap { item -> Thing? in
        guard case .object(let o) = item, case .string(let id)? = o["id"], case .string(let title)? = o["title"] else { return nil }
        var t = Thing(id: ThingID(id), title: title, when: .day(now.day, part: nil))
        switch id {
        case "p1": t.when = .none; t.deadline = Deadline(day: day("2026-12-04")); t.work = Work(unit: .hours, total: 20)
        case "f1": t.kind = .fixed; t.when = .weekly(.tue, time("10:00")); t.minutes = 110
        default: break
        }
        return t
    }
    return Reducer.settle(OffloadState(things: things), now: now)
}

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

private let cases = load()
private let caseIDs = ["c01", "c02", "c03", "c04", "c05", "c06", "c07", "c08", "c09", "c10", "c11", "c12",
                       "c13", "c14", "c15", "c16", "c17", "c18", "c19", "c20", "c21", "c22", "c23", "c24"]
/// From results_haiku.md: c22 created a thing where an ask was expected.
private let knownFailures: Set<String> = ["c22"]

@Test func allTwentyFourConvertedCasesAreLoaded() {
    #expect(cases.count == 24)
    #expect(cases.filter { !$0.unsupported.isEmpty }.map(\.id) == ["c19"])
}

@Test(arguments: caseIDs)
func convertedCaptureCase(_ id: String) throws {
    let c = try #require(cases.first { $0.id == id })
    let e = try #require(Interpreter.parse(message(c.expected)).understanding, "expected answer did not parse")
    let h = try #require(Interpreter.parse(message(c.haiku)).understanding, "Haiku answer did not parse")
    #expect(e.rejected.isEmpty && h.rejected.isEmpty)
    #expect(h.say != nil)

    let eo = Reducer.reduce(c.existing, e.ops, now: c.now, source: id)
    let ho = Reducer.reduce(c.existing, h.ops, now: c.now, source: id)
    #expect(eo.rejected.isEmpty, "expected answer rejected: \(eo.rejected)")
    #expect(ho.rejected.isEmpty, "Haiku answer rejected: \(ho.rejected)")
    #expect(Reducer.undo(ho) == c.existing)

    let ef = facts(eo, before: c.existing, today: c.now.day), hf = facts(ho, before: c.existing, today: c.now.day)
    if knownFailures.contains(id) { #expect(ef != hf) } else { #expect(ef == hf) }
}

/// The same 24 answers through the whole session: words → held → call → placed, undo, nothing lost.
@Test(arguments: caseIDs)
func convertedCaseThroughTheSession(_ id: String) throws {
    let c = try #require(cases.first { $0.id == id })
    var s = Session(Snapshot(state: c.existing))
    let at = date(c.now.day.iso, c.now.time.hhmm)
    _ = s.handle(.startListening(voice: true), at: at)
    let effects = s.handle(.finish("fake words for \(id)"), at: at)
    guard case .interpret(let call)? = effects.last else { Issue.record("no call: \(effects)"); return }
    #expect(call.now == c.now)
    _ = s.handle(.interpreted(token: call.token, Interpreter.parse(message(c.haiku))), at: at)
    #expect(s.queue.isEmpty)
    switch s.phase {
    case .placing, .unclear: break
    default: Issue.record("unexpected phase \(s.phase)")
    }
    if s.canUndo {
        _ = s.handle(.undo, at: at)
        #expect(s.state == c.existing)
    }
}
