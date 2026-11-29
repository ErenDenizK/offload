import Foundation

public enum OpError: Error, Hashable, Sendable {
    case unknownID(ThingID)
    case emptyTitle
    case alreadyClosed(ThingID)
    case notClosed(ThingID)
    case notAWork(ThingID)
    /// Moving a work happens through its deadline or "bugün değil", not by day.
    case isAWork(ThingID)
    /// Fixed entries pass; they are not ticked, skipped or measured.
    case fixedEntry(ThingID)
    case notForFixedEntry(String)
    case noOpenShareToday(ThingID)
    case notOnToday(ThingID)
    case dayInPast(Day)
    case badAmount(Double)
    case workHasNoDay
    case badSay(String)
    case duplicate(String)
}

/// The inverse of one applied operation: the things as they were, and the ids it added.
public struct Undo: Hashable, Sendable {
    public var before: [Thing]
    public var added: [ThingID]
    public var nextNumber: Int
}

public struct Outcome: Hashable, Sendable {
    public var state: OffloadState
    /// Applied operations in order, each with its inverse.
    public var applied: [Op]
    public var undos: [Undo]
    /// Op index → why it was not applied. The other operations still apply.
    public var rejected: [Int: OpError]
    public var say: String?
    public var unclear: Action?
}

public enum Reducer {
    /// Applies the operations of one utterance in order. Invalid ones are skipped with a typed error.
    public static func reduce(_ state: OffloadState, _ ops: [Op], now: Now, source: String? = nil,
                              settings: DaySettings = .init()) -> Outcome {
        var out = Outcome(state: state, applied: [], undos: [], rejected: [:], say: nil, unclear: nil)
        for (i, op) in ops.enumerated() {
            do {
                switch op.action {
                case .say(let text):
                    guard out.say == nil else { throw OpError.duplicate("say") }
                    try checkSay(text)
                    out.say = text
                case .unclear:
                    guard out.unclear == nil else { throw OpError.duplicate("unclear") }
                    out.unclear = op.action
                default:
                    let (next, undo) = try apply(op.action, to: out.state, now: now, source: source, settings: settings)
                    out.state = next
                    out.applied.append(op)
                    out.undos.append(undo)
                }
            } catch let e as OpError {
                out.rejected[i] = e
            } catch {
                preconditionFailure("apply throws only OpError")
            }
        }
        return out
    }

    /// Applies one action and returns the new state with its inverse.
    public static func apply(_ action: Action, to state: OffloadState, now: Now, source: String? = nil,
                             settings: DaySettings = .init()) throws -> (OffloadState, Undo) {
        var s = state
        try mutate(action, &s, now: now, source: source, settings: settings)
        let old = Dictionary(uniqueKeysWithValues: state.things.map { ($0.id, $0) })
        let undo = Undo(before: s.things.compactMap { t in old[t.id].flatMap { $0 != t ? $0 : nil } },
                        added: s.things.map(\.id).filter { old[$0] == nil },
                        nextNumber: state.nextNumber)
        return (s, undo)
    }

    public static func undo(_ undo: Undo, in state: OffloadState) -> OffloadState {
        var s = state
        s.things.removeAll { undo.added.contains($0.id) }
        for t in undo.before { s[t.id] = t }
        s.nextNumber = undo.nextNumber
        return s
    }

    /// Undoes a whole utterance ("geri al").
    public static func undo(_ outcome: Outcome) -> OffloadState {
        outcome.undos.reversed().reduce(outcome.state) { undo($1, in: $0) }
    }

    /// Re-plans every open work, nearest deadline first (for example when the app opens on a new day).
    public static func settle(_ state: OffloadState, now: Now, settings: DaySettings = .init()) -> OffloadState {
        let works = state.things.filter { $0.state == .open && $0.work != nil && $0.deadline != nil }
            .sorted { ($0.deadline!.day, $0.id) < ($1.deadline!.day, $1.id) }
        return works.reduce(state) { replan($1.id, in: $0, now: now, settings: settings) }
    }

    /// Re-plans one work over the days from today (or tomorrow, once today's share is closed) to its deadline.
    public static func replan(_ id: ThingID, in state: OffloadState, now: Now, settings: DaySettings = .init()) -> OffloadState {
        guard var t = state[id], t.state == .open, var w = t.work, let deadline = t.deadline else { return state }
        let today = now.day
        let start = (w.share(on: today).map { $0.status == .open } ?? true) ? today : today.adding(days: 1)
        let window = start <= deadline.day ? (0...start.days(until: deadline.day)).map { start.adding(days: $0) } : []
        let inWindow = { (sh: Share) in sh.status == .open && sh.day >= start }
        let others = state.things.filter { $0.id != id && $0.state == .open }.compactMap(\.work)
        var capacity: [Day: Double] = [:]
        for d in window {
            if w.unit == .steps { capacity[d] = w.remaining; continue }
            let taken = others.filter { $0.unit == .hours }.compactMap { $0.share(on: d) }.filter { $0.status == .open }.reduce(0) { $0 + $1.amount }
            let free = DayView.freeHours(state, on: d, now: now, settings: settings, until: deadline)
            capacity[d] = max(0, min(free, settings.maxWorkHoursPerDay) - taken)
        }
        let existing = Dictionary(uniqueKeysWithValues: w.shares.filter(inWindow).map { ($0.day, $0.amount) })
        let plan = Planner.plan(remaining: w.remaining, granule: w.unit.granule, window: window, capacity: capacity, existing: existing)
        let doneByDay = Dictionary(uniqueKeysWithValues: w.shares.filter(inWindow).map { ($0.day, $0.done) })
        w.shares = w.shares.filter { !inWindow($0) || $0.done > 0 && plan.shares[$0.day] == nil }
            + plan.shares.map { Share(day: $0.key, amount: $0.value, done: doneByDay[$0.key] ?? 0) }
        w.shares.sort { $0.day < $1.day }
        t.work = w
        var s = state
        s[id] = t
        return s
    }

    // MARK: - One action

    private static func mutate(_ action: Action, _ s: inout OffloadState, now: Now, source: String?, settings: DaySettings) throws {
        let today = now.day
        func open(_ id: ThingID) throws -> Thing {
            guard let t = s[id] else { throw OpError.unknownID(id) }
            guard t.state == .open else { throw OpError.alreadyClosed(id) }
            return t
        }
        func work(_ t: Thing) throws -> Work {
            if t.kind == .fixed { throw OpError.fixedEntry(t.id) }
            guard let w = t.work else { throw OpError.notAWork(t.id) }
            return w
        }
        func checkDay(_ when: When) throws {
            if let d = when.day, d < today { throw OpError.dayInPast(d) }
        }
        func finish(_ t: inout Thing, _ state: ThingState) {
            t.state = state
            t.closedOn = today
            t.work?.shares.removeAll { $0.status == .open && $0.day >= today }
        }
        func store(_ t: Thing, replan: Bool) {
            s[t.id] = t
            if replan { s = Reducer.replan(t.id, in: s, now: now, settings: settings) }
        }

        switch action {
        case .add(let n):
            guard !n.title.trimmingCharacters(in: .whitespaces).isEmpty else { throw OpError.emptyTitle }
            try checkDay(n.when)
            let measured = n.hours != nil || !n.steps.isEmpty
            if n.kind == .fixed {
                if measured { throw OpError.notForFixedEntry("measure") }
                if n.deadline != nil { throw OpError.notForFixedEntry("deadline") }
                if n.when == .none || n.when.day != nil && n.when.start(on: n.when.day!) == nil { throw OpError.notForFixedEntry("no time") }
            }
            if measured, n.when != .none { throw OpError.workHasNoDay }
            if let h = n.hours, !isMultiple(h, of: 0.5) { throw OpError.badAmount(h) }
            var id: ThingID
            repeat {
                id = ThingID("n\(s.nextNumber)")
                s.nextNumber += 1
            } while s[id] != nil
            let w = measured ? Work(unit: n.hours != nil ? .hours : .steps, total: n.hours ?? Double(n.steps.count), stepNames: n.steps) : nil
            s.things.append(Thing(id: id, title: n.title, area: n.area ?? .myself, group: n.group, kind: n.kind, when: n.when,
                                  deadline: n.deadline, minutes: n.minutes, note: n.note, source: source, work: w))
            s = replan(id, in: s, now: now, settings: settings)

        case .edit(let id, let p):
            guard var t = s[id] else { throw OpError.unknownID(id) }
            if let title = p.title {
                guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { throw OpError.emptyTitle }
                t.title = title
            }
            if let a = p.area { t.area = a }
            t.group = p.group.apply(to: t.group)
            t.note = p.note.apply(to: t.note)
            t.minutes = p.minutes.apply(to: t.minutes)
            t.deadline = p.deadline.apply(to: t.deadline)
            if t.kind == .fixed, t.deadline != nil { throw OpError.notForFixedEntry("deadline") }
            if let h = p.hours {
                if t.kind == .fixed { throw OpError.notForFixedEntry("measure") }
                guard isMultiple(h, of: 0.5) else { throw OpError.badAmount(h) }
                if t.work == nil {
                    guard t.when == .none else { throw OpError.workHasNoDay }
                    t.work = Work(unit: .hours, total: h)
                } else if t.work!.unit == .hours {
                    t.work!.total = h
                } else {
                    throw OpError.badAmount(h)
                }
            }
            store(t, replan: true)

        case .close(let id):
            var t = try open(id)
            if t.kind == .fixed { throw OpError.fixedEntry(id) }
            guard var w = t.work else {
                finish(&t, .done)
                return store(t, replan: false)
            }
            guard let i = w.shares.firstIndex(where: { $0.day == today && $0.status == .open }) else { throw OpError.noOpenShareToday(id) }
            w.shares[i].status = .closed
            w.shares[i].done = max(w.shares[i].done, w.shares[i].amount)
            t.work = w
            if w.remaining == 0 { finish(&t, .done) }
            store(t, replan: true)

        case .closePart(let id, let amount):
            var t = try open(id)
            var w = try work(t)
            guard amount > 0, isMultiple(amount, of: w.unit.granule) else { throw OpError.badAmount(amount) }
            if let i = w.shares.firstIndex(where: { $0.day == today }) {
                w.shares[i].done += amount
                w.shares[i].amount = w.shares[i].done
                w.shares[i].status = .closed
            } else {
                w.shares.append(Share(day: today, amount: amount, done: amount, status: .closed))
                w.shares.sort { $0.day < $1.day }
            }
            t.work = w
            if w.remaining == 0 { finish(&t, .done) }
            store(t, replan: true)

        case .notToday(let id):
            var t = try open(id)
            if t.kind == .fixed { throw OpError.fixedEntry(id) }
            if var w = t.work {
                guard let i = w.shares.firstIndex(where: { $0.day == today && $0.status == .open }) else { throw OpError.noOpenShareToday(id) }
                w.shares[i].status = .skipped
                w.shares[i].amount = 0
                t.work = w
                return store(t, replan: true)
            }
            switch t.when {
            case .day(let d, let part) where d == today: t.when = .day(today.adding(days: 1), part: part)
            case .time(let d, let time) where d == today: t.when = .time(today.adding(days: 1), time)
            default: throw OpError.notOnToday(id)
            }
            store(t, replan: false)

        case .move(let id, let when):
            var t = try open(id)
            if t.work != nil { throw OpError.isAWork(id) }
            try checkDay(when)
            t.when = when
            store(t, replan: false)

        case .drop(let id):
            var t = try open(id)
            finish(&t, .dropped)
            store(t, replan: false)

        case .restore(let id):
            guard var t = s[id] else { throw OpError.unknownID(id) }
            if t.state != .open {
                t.state = .open
                t.closedOn = nil
                return store(t, replan: true)
            }
            guard var w = t.work, let i = w.shares.firstIndex(where: { $0.day == today && $0.status != .open }) else {
                throw OpError.notClosed(id)
            }
            // "Geri aç" reopens today's share; effort beyond the share stays logged.
            w.shares[i].done = max(0, w.shares[i].done - w.shares[i].amount)
            w.shares[i].status = .open
            t.work = w
            store(t, replan: true)

        case .closeWork(let id):
            var t = try open(id)
            _ = try work(t)
            finish(&t, .done)
            store(t, replan: false)

        case .say, .unclear:
            break
        }
    }

    private static func isMultiple(_ x: Double, of g: Double) -> Bool {
        let q = x / g
        return abs(q - q.rounded()) < 1e-9
    }

    private static let praise = ["harika", "aferin", "süper", "tebrik", "bravo", "mükemmel", "helal"]

    /// The bot's line: one short sentence, no exclamation mark, no praise (CLAUDE.md, tech note).
    static func checkSay(_ text: String) throws {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, t.count <= 140, !t.contains("!") else { throw OpError.badSay(text) }
        let lower = t.lowercased()
        if praise.contains(where: lower.contains) { throw OpError.badSay(text) }
        // A sentence end followed by more words means two sentences.
        let chars = Array(t)
        for (i, c) in chars.enumerated() where ".?…".contains(c) && i + 2 < chars.count {
            if chars[i + 1] == " ", chars[i + 2].isLetter { throw OpError.badSay(text) }
        }
    }
}
