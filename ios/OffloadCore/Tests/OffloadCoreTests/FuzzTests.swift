import Foundation
import Testing
@testable import OffloadCore

/// Seeded, dependency-free generator so every fuzz run is the same run.
struct Rng {
    var s: UInt64
    init(_ seed: Int) { s = UInt64(truncatingIfNeeded: seed) &* 0x9E37_79B9_7F4A_7C15 &+ 1 }
    mutating func next(_ n: Int) -> Int {
        s = s &* 6364136223846793005 &+ 1442695040888963407
        return Int((s >> 33) % UInt64(max(1, n)))
    }
    mutating func pick<T>(_ a: [T]) -> T { a[next(a.count)] }
    mutating func chance(_ percent: Int) -> Bool { next(100) < percent }
}

private func advance(_ n: Now, minutes m: Int) -> Now {
    let total = n.time.minutes + m
    return Now(day: n.day.adding(days: total / 1440), time: ClockTime(hour: (total % 1440) / 60, minute: total % 60)!)
}

private let titles = ["Duş al", "Fatura öde", "Dönem projesi", "Lab report", "Süt al", "Grup toplantısı", "Kira", "Pasaport"]

private func randomWhen(_ r: inout Rng, today: Day) -> When {
    let d = today.adding(days: r.pick([-2, 0, 0, 1, 2, 3, 5, 9, 30, 5000]))
    let t = ClockTime(hour: r.next(24), minute: r.pick([0, 15, 30, 45]))!
    switch r.next(5) {
    case 0, 1: return .none
    case 2: return .day(d, part: r.chance(50) ? r.pick(PartOfDay.allCases) : nil)
    case 3: return .time(d, t)
    default: return .weekly(r.pick(Weekday.allCases), t)
    }
}

private func randomDeadline(_ r: inout Rng, today: Day) -> Deadline? {
    guard r.chance(60) else { return nil }
    return Deadline(day: today.adding(days: r.pick([-20, -1, 0, 1, 2, 4, 6, 10, 40, 200, 5000])),
                    time: r.chance(40) ? ClockTime(hour: r.next(24), minute: 0) : nil)
}

/// A random operation, valid or not, mostly about things that exist.
func randomAction(_ s: OffloadState, _ r: inout Rng, today: Day) -> Action {
    let id: ThingID = !s.things.isEmpty && r.chance(85) ? r.pick(s.things).id : ThingID("x\(r.next(9))")
    let amount = r.pick([0.5, 1, 1, 1.5, 2, 3, 0.25, 0, 5000])
    switch r.next(13) {
    case 0, 1, 2:
        let kind: Kind = r.chance(20) ? .fixed : .thing
        let hours: Double? = r.pick([nil, nil, nil, 0.5, 1, 3, 7.5, 20, 60, 0.3, 1001])
        let steps = r.chance(15) ? (0..<r.pick([1, 2, 3, 4, 60])).map { "Adım \($0)" } : []
        return .add(NewThing(title: r.chance(3) ? " " : r.pick(titles), kind: kind, area: r.pick(Area.allCases),
                             group: r.chance(30) ? r.pick(["Ev", "Okul", "Alışveriş"]) : nil, when: randomWhen(&r, today: today),
                             deadline: randomDeadline(&r, today: today), minutes: r.pick([nil, nil, 30, 90, 180, 0, 2000]),
                             note: r.chance(20) ? "Not" : nil, hours: hours, steps: steps))
    case 3:
        let deadline: Patch<Deadline> = r.chance(50) ? .unchanged : r.chance(30) ? .clear : .set(randomDeadline(&r, today: today) ?? Deadline(day: today))
        return .edit(id, ThingPatch(title: r.chance(30) ? "Yeni ad" : nil, area: r.chance(20) ? r.pick(Area.allCases) : nil,
                                    group: r.pick([.unchanged, .clear, .set("Ev")]), note: r.pick([.unchanged, .clear, .set("x")]),
                                    deadline: deadline, minutes: r.pick([.unchanged, .clear, .set(45), .set(-5)]),
                                    hours: r.pick([nil, nil, 2, 15, 0.7, 4000])))
    case 4: return .close(id)
    case 5: return .closePart(id, amount: amount)
    case 6: return .notToday(id)
    case 7: return .move(id, randomWhen(&r, today: today))
    case 8: return .drop(id)
    case 9: return .restore(id)
    case 10: return .closeWork(id)
    case 11: return .say(r.pick(["Tamam.", "Harika!", "Tuttum. Başka?", "Duydum."]))
    default: return .unclear(question: "Hangisi?", choices: ["A", "B"])
    }
}

/// Every invariant the state must keep, as readable violations (empty = all hold).
func violations(_ s: OffloadState, now: Now, settings: DaySettings = .init()) -> [String] {
    var v: [String] = []
    let today = now.day
    if Set(s.things.map(\.id)).count != s.things.count { v.append("duplicate ids") }
    let onToday = Set(DayView.things(s, on: today, today: today).map(\.id))
    for t in s.things {
        let tag = "\(t.id)"
        if t.id.rawValue.hasPrefix("n"), let k = Int(t.id.rawValue.dropFirst()), k >= s.nextNumber { v.append("\(tag) id ahead of counter") }
        if (t.state == .open) != (t.closedOn == nil) { v.append("\(tag) closedOn does not match state") }
        if t.title.trimmingCharacters(in: .whitespaces).isEmpty { v.append("\(tag) empty title") }
        if let m = t.minutes, !(1...1440).contains(m) { v.append("\(tag) minutes \(m)") }
        switch t.when {
        case .weekly: if t.kind != .fixed { v.append("\(tag) weekly but not fixed") }
        case .day(_, nil): v.append("\(tag) a bare day not held as pickedFor")
        case .time, .day, .none: break
        }
        if t.pickedFor != nil, t.kind != .thing || t.when != .none { v.append("\(tag) picked day beside a time or on a fixed entry") }
        // A picked day or a deadline that passed rolls into today as a fact (never an overdue state).
        if t.state == .open, t.kind == .thing, t.work == nil, t.pickedFor.map({ $0 <= today }) ?? false, !onToday.contains(t.id) {
            v.append("\(tag) picked for \(t.pickedFor!) but not in today")
        }
        if t.state == .open, t.kind == .thing, t.deadline.map({ $0.day <= today }) ?? false, !onToday.contains(t.id) {
            v.append("\(tag) deadline \(t.deadline!.day) but not in today")
        }
        if t.kind == .fixed {
            if t.work != nil || t.deadline != nil { v.append("\(tag) fixed with work or deadline") }
            switch t.when {
            case .time, .weekly: break
            case .day, .none: v.append("\(tag) fixed without a time")
            }
        }
        guard let w = t.work else { continue }
        if t.kind != .thing || t.when != .none { v.append("\(tag) work with a day or fixed") }
        let g = w.unit.granule
        func onGrid(_ x: Double) -> Bool { abs(x / g - (x / g).rounded()) < 1e-9 }
        switch w.unit {
        case .hours: if !(w.total > 0 && w.total <= Limits.maxHours && onGrid(w.total)) { v.append("\(tag) hours total \(w.total)") }
        case .steps: if w.total != Double(w.stepNames.count) { v.append("\(tag) steps total \(w.total) for \(w.stepNames.count) names") }
        }
        if zip(w.shares, w.shares.dropFirst()).contains(where: { $0.day >= $1.day }) { v.append("\(tag) shares not one per day in order") }
        for sh in w.shares {
            if sh.amount < 0 || sh.done < 0 || !onGrid(sh.amount) || !onGrid(sh.done) { v.append("\(tag) share \(sh)") }
            if sh.status == .skipped && sh.amount != 0 { v.append("\(tag) skipped share with hours") }
        }
        let future = w.shares.filter { $0.status == .open && $0.day >= today }
        let planned = future.reduce(0) { $0 + $1.amount }
        if t.state == .open {
            if planned > w.remaining + 1e-9 { v.append("\(tag) planned \(planned) > remaining \(w.remaining)") }
            if abs(planned + w.unplaced(from: today) - w.remaining) > 1e-9 { v.append("\(tag) planned + unplaced != remaining") }
            if future.contains(where: { $0.amount < g }) { v.append("\(tag) open share below one granule") }
            if let d = t.deadline {
                if future.contains(where: { $0.day > d.day }) { v.append("\(tag) share after deadline") }
            } else if t.pickedFor == nil ? !future.isEmpty : future.count > 1 {
                v.append("\(tag) shares without a deadline beyond one picked day")
            }
            if let p = t.pickedFor, future.contains(where: { $0.day < p }) { v.append("\(tag) share before its picked day") }
        } else if let c = t.closedOn, w.shares.contains(where: { $0.status == .open && $0.day >= c }) {
            v.append("\(tag) closed work still planned")
        }
    }
    // No day holds more work than its free time (what does not fit is `unplaced`, not over-planned).
    let days = Set(s.things.filter { $0.state == .open }.compactMap(\.work).filter { $0.unit == .hours }
        .flatMap(\.shares).filter { $0.status == .open && $0.day >= today }.map(\.day))
    for d in days {
        let load = s.things.filter { $0.state == .open }.compactMap(\.work).filter { $0.unit == .hours }
            .compactMap { $0.share(on: d) }.filter { $0.status == .open }.reduce(0) { $0 + $1.amount }
        let cap = min(DayView.freeHours(s, on: d, now: now, settings: settings), settings.maxWorkHoursPerDay)
        if load > cap + 1e-9 { v.append("\(d) holds \(load) h, free \(cap) h") }
    }
    // Nothing is ever overdue, late or behind: no such word in the stored state.
    if let text = try? String(data: JSONEncoder().encode(s), encoding: .utf8),
       ["overdue", "late\"", "behind"].contains(where: text.lowercased().contains) {
        v.append("guilt word in stored state")
    }
    return v
}

@Test(arguments: Array(0..<40))
func randomSequencesKeepEveryInvariant(_ seed: Int) throws {
    var r = Rng(seed)
    var s = OffloadState()
    var n = Now(day: day("2026-11-28"), time: ClockTime(hour: r.next(24), minute: 0)!)
    let length = 1 + r.next(200)
    // The plan is valid as of the last change; time passing alone does not re-plan (the app settles on open).
    var plannedAt = n
    for step in 0..<length {
        n = advance(n, minutes: r.pick([0, 0, 5, 30, 90, 240, 600]))
        let batch = (0..<(1 + r.next(3))).map { _ in Op(randomAction(s, &r, today: n.day)) }
        let out = Reducer.reduce(s, batch, now: n)
        if !out.applied.isEmpty { plannedAt = n }
        let broken = violations(out.state, now: plannedAt)
        try #require(broken.isEmpty, "seed \(seed) step \(step) after \(batch.map(\.action)): \(broken)")
        try #require(Reducer.undo(out) == s, "seed \(seed) step \(step): undo is not exact for \(batch.map(\.action))")
        if step % 25 == 0 {
            let stored = try JSONDecoder().decode(OffloadState.self, from: try JSONEncoder().encode(out.state))
            try #require(stored == out.state, "seed \(seed) step \(step): storage round trip")
        }
        s = out.state
    }
}

@Test(arguments: Array(0..<20))
func singleOperationsUndoExactly(_ seed: Int) throws {
    var r = Rng(seed + 1000)
    var s = OffloadState()
    let n = saturday
    for _ in 0..<60 { s = Reducer.reduce(s, [Op(randomAction(s, &r, today: n.day))], now: n).state }
    for _ in 0..<100 {
        let a = randomAction(s, &r, today: n.day)
        guard let (next, undo) = try? Reducer.apply(a, to: s, now: n) else { continue }
        try #require(Reducer.undo(undo, in: next) == s, "undo of \(a)")
    }
}

// MARK: - The decoder never crashes

private let keys = ["op", "id", "title", "kind", "area", "group", "day", "time", "part", "weekly", "minutes", "deadline", "deadline_time",
                    "note", "hours", "steps", "amount", "text", "question", "choices", "span", "when_said", "deadline_said", "ops", "x", ""]
private let opNames = ["add", "edit", "close", "close_part", "not_today", "move", "drop", "restore", "close_work", "say", "unclear", "create", ""]

private func randomValue(_ r: inout Rng, depth: Int) -> JSONValue {
    switch r.next(depth > 3 ? 4 : 7) {
    case 0: return .null
    case 1: return .bool(r.chance(50))
    case 2: return .number(r.pick([0, -0.0, 0.5, 1, 1.3, 2, 20, 1440, 1441, -3, 1e300, -1e300, 1e-300, 9.2e18, Double.leastNonzeroMagnitude]))
    case 3: return .string(r.pick(["", " ", "t1", "n1", "2026-11-28", "2026-02-30", "25:00", "19:00", "evening", "tue", "fixed",
                                   "haftaya salı", "Friday 5 pm", "ömür", "\u{0}", String(repeating: "a", count: 600), "🙂"]))
    case 4: return .array((0..<r.next(5)).map { _ in randomValue(&r, depth: depth + 1) })
    default: return randomObject(&r, depth: depth + 1)
    }
}

private func randomObject(_ r: inout Rng, depth: Int) -> JSONValue {
    var o: [String: JSONValue] = [:]
    if r.chance(90) { o["op"] = r.chance(90) ? .string(r.pick(opNames)) : randomValue(&r, depth: depth) }
    for _ in 0..<r.next(6) { o[r.pick(keys)] = randomValue(&r, depth: depth) }
    return .object(o)
}

private func decodeSafely(_ data: Data) throws {
    do {
        let b = try OpDecoder.decode(data)
        for op in b.ops { #expect(try Op(json: op.json) == op) }
        // Whatever decodes also reduces without trapping.
        _ = Reducer.reduce(OffloadState(things: [Thing(id: "t1", title: "Duş", when: .day(saturday.day, part: nil))]), b.ops, now: saturday)
    } catch is DecodeError {
        // a typed error is the expected failure
    }
}

@Test func randomJSONNeverCrashesTheDecoder() throws {
    var r = Rng(7)
    for _ in 0..<3000 {
        let ops = JSONValue.array((0..<r.next(4)).map { _ in randomObject(&r, depth: 0) })
        let root: JSONValue = r.chance(90) ? .object(["ops": ops]) : randomValue(&r, depth: 0)
        try decodeSafely(try JSONEncoder().encode(root))
        if case .array(let items) = ops {
            for item in items {
                if let o = try? Op(json: item) { #expect(try Op(json: o.json) == o) }
            }
        }
    }
}

private let validBatch = #"{"ops":[{"op":"add","title":"Dönem projesi","deadline":"2026-12-04","hours":20,"deadline_said":"cumaya kadar"},{"op":"close_part","id":"t1","amount":1.5},{"op":"move","id":"t1","day":"2026-11-30","time":"09:00"},{"op":"say","text":"Tuttum."}]}"#

@Test func mutatedJSONNeverCrashesTheDecoder() throws {
    let bytes = Array(validBatch.utf8)
    try decodeSafely(Data(bytes))
    for cut in 0..<bytes.count { try decodeSafely(Data(bytes[0..<cut])) }  // every truncation
    var r = Rng(11)
    for _ in 0..<3000 {
        var b = bytes
        for _ in 0..<(1 + r.next(4)) {
            let i = r.next(b.count)
            switch r.next(4) {
            case 0: b[i] = UInt8(r.next(256))                       // any byte, invalid UTF-8 included
            case 1: b.insert(r.pick([0xFF, 0xC3, 0x00, 0x22, 0x7B, 0x5B, 0x2C, 0x3A]), at: i)
            case 2: b.remove(at: i)
            default: b.insert(contentsOf: Array(r.pick(["9e999", "-1", "null", "true", "\"x\"", "[]", "{}", "1e308"]).utf8), at: i)
            }
            if b.isEmpty { b = [0x7B] }
        }
        try decodeSafely(Data(b))
    }
}

@Test func hostileInputGetsTypedErrors() throws {
    let deep = String(repeating: "[", count: 100_000) + String(repeating: "]", count: 100_000)
    #expect(throws: DecodeError.tooDeep) { try OpDecoder.decode(Data((#"{"ops":"# + deep + "}").utf8)) }
    let big = #"{"ops":[{"op":"say","text":""# + String(repeating: "a", count: 2_000_000) + #""}]}"#
    #expect(throws: DecodeError.tooLarge) { try OpDecoder.decode(Data(big.utf8)) }
    #expect(throws: DecodeError.duplicateKey("id")) { try OpDecoder.decode(Data(#"{"ops":[{"op":"close","id":"t1","id":"t2"}]}"#.utf8)) }
    #expect(throws: DecodeError.duplicateKey("ops")) { try OpDecoder.decode(Data(#"{"ops":[],"ops":[{"op":"close","id":"t2"}]}"#.utf8)) }
    // The same key in two different objects is fine, and keys inside strings are not keys.
    #expect(throws: Never.self) { try OpDecoder.decode(Data(#"{"ops":[{"op":"close","id":"t1"},{"op":"close","id":"t2"}]}"#.utf8)) }
    #expect(throws: Never.self) { try OpDecoder.decode(Data(#"{"ops":[{"op":"say","text":"\"id\": \"id\":"}]}"#.utf8)) }
    var invalid = Data(#"{"ops":[{"op":"say","text":""#.utf8)
    invalid.append(contentsOf: [0xFF, 0xFE])
    invalid.append(contentsOf: Array(#""}]}"#.utf8))
    #expect(throws: DecodeError.notJSON) { try OpDecoder.decode(invalid) }
    #expect(try OpDecoder.decode(Data(#"{"ops":[{"op":"add","title":"x","hours":1e308}]}"#.utf8)).rejected
        == [0: .badValue(op: "add", field: "hours", reason: "too large")])
}
