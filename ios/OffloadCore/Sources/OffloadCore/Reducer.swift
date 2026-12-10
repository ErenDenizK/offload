import Foundation

public enum OpError: Error, Hashable, Sendable {
    case unknownID(ThingID)
    case emptyTitle
    case alreadyClosed(ThingID)
    case notClosed(ThingID)
    case notAWork(ThingID)
    /// A work is moved by its deadline, "bugün değil" or a picked day, never to a time or part of day.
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
    /// A day more than ten years away (or a deadline more than ten years back).
    case dayTooFar(Day)
    /// The order asked for would put a thing after itself, straight or through others.
    case afterItself(ThingID)
}

/// A date the code could not settle: the session asks one short question about this field only.
public struct DateQuestion: Hashable, Sendable {
    /// Index of the operation in the batch.
    public var op: Int
    public var field: DateField
    public var phrase: String
    /// Two or more readings to choose from; empty when the words are in no table and the model gave
    /// no plausible value.
    public var candidates: [Moment]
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
    /// The batch index of each applied operation (to match `questions` to what they belong to).
    public var appliedAt: [Int] = []
    public var undos: [Undo]
    /// Op index → why it was not applied. The other operations still apply.
    public var rejected: [Int: OpError]
    public var say: String?
    public var unclear: Action?
    public var questions: [DateQuestion] = []
    /// True when this utterance id was already applied: nothing was changed.
    public var replayed = false
    /// The utterance id this outcome recorded (nil when none was given or it was a replay).
    public var utterance: String?
}

public enum Reducer {
    /// Applies the operations of one utterance in order. Invalid ones are skipped with a typed error.
    /// `utterance` makes the batch idempotent: the same id applied again changes nothing.
    /// Date words in `Op.said` are resolved by `dates` (see `resolveDates`).
    public static func reduce(_ state: OffloadState, _ ops: [Op], now: Now, source: String? = nil, utterance: String? = nil,
                              dates: any DateResolver = TableDateResolver(.mixed), settings: DaySettings = .init()) -> Outcome {
        var out = Outcome(state: state, applied: [], undos: [], rejected: [:], say: nil, unclear: nil)
        if let utterance {
            if state.appliedUtterances.contains(utterance) {
                out.replayed = true
                return out
            }
            out.state.appliedUtterances.append(utterance)
            out.utterance = utterance
        }
        for (i, raw) in ops.enumerated() {
            do {
                let (resolved, questions) = resolveDates(raw, index: i, now: now, dates: dates)
                out.questions += questions
                guard let op = resolved else { continue }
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
                    out.appliedAt.append(i)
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
        // Any change can move free time (a new timed entry, a dropped class), so every work is re-planned.
        s = settle(s, now: now, settings: settings)
        let old = Dictionary(uniqueKeysWithValues: state.things.map { ($0.id, $0) })
        let undo = Undo(before: s.things.compactMap { t in old[t.id].flatMap { $0 != t ? $0 : nil } },
                        added: s.things.map(\.id).filter { old[$0] == nil },
                        nextNumber: state.nextNumber)
        return (s, undo)
    }

    public static func undo(_ undo: Undo, in state: OffloadState) -> OffloadState {
        var s = state
        // A thing that goes hands what came after it to the thing it came after: no `after` names a thing that is gone.
        for id in undo.added {
            guard let gone = s[id] else { continue }
            for i in s.things.indices where s.things[i].after == id { s.things[i].after = gone.after }
        }
        s.things.removeAll { undo.added.contains($0.id) }
        for t in undo.before { s[t.id] = t }
        s.nextNumber = undo.nextNumber
        return s
    }

    /// Undoes a whole utterance ("geri al"), including its utterance id.
    public static func undo(_ outcome: Outcome) -> OffloadState { undo(outcome, in: outcome.state) }

    /// Undoes a whole utterance in a state that may have moved on since.
    public static func undo(_ outcome: Outcome, in state: OffloadState) -> OffloadState {
        var s = outcome.undos.reversed().reduce(state) { undo($1, in: $0) }
        if let u = outcome.utterance, let i = s.appliedUtterances.lastIndex(of: u) { s.appliedUtterances.remove(at: i) }
        return s
    }

    /// An outcome whose undo puts `things` back as they were and forgets `utterance`. For a change whose
    /// undo must outlive the process that made it (an answer given from a notification): only the things
    /// as they were are stored, and the outcome is made again from them when the app opens.
    public static func restoring(_ things: [Thing], utterance: String?, in state: OffloadState) -> Outcome {
        var out = Outcome(state: state, applied: [], undos: [Undo(before: things, added: [], nextNumber: state.nextNumber)], rejected: [:])
        out.utterance = utterance
        return out
    }

    // MARK: - Date words

    /// How far ahead a value the model computed may lie when the words themselves were not understood.
    public static let plausibleDays = 366

    /// Resolves the spoken date words of one op. Three outcomes per field:
    /// - resolved by the table: the code's value replaces whatever the model computed (code does the arithmetic);
    /// - ambiguous: a question with the candidates; the field is left out;
    /// - not in any table: the model's absolute value if it is plausible (from today up to a year ahead),
    ///   otherwise a question with no candidates; the field is left out.
    /// A field left out drops only that field; the op is skipped only when it means nothing without it
    /// (a move, a fixed entry). Returns nil for a skipped op.
    static func resolveDates(_ op: Op, index: Int, now: Now, dates: any DateResolver) -> (Op?, [DateQuestion]) {
        guard !op.said.isEmpty else { return (op, []) }
        var questions: [DateQuestion] = []
        let today = now.day
        func plausible(_ d: Day?) -> Bool { d.map { $0 >= today && today.days(until: $0) <= plausibleDays } ?? false }

        /// .some(value) when settled (value may be nil = undated); nil when a question was asked.
        func settle<T>(_ field: DateField, given: T?, givenDay: Day?, week: (Moment) -> T?, from moment: (Moment) -> T) -> T?? {
            guard let words = op.said[field] else { return .some(given) }
            // A repetition is not computed by the tables: treated as words not in any table.
            let reading = dates.resolve(words, now: now).flatMap { $0.isRepeating ? nil : $0 }
            if let r = reading, r.isUndated { return .some(nil) }
            if let r = reading, r.isWeek, let m = r.candidates.first {
                if let v = week(m) { return .some(v) }
                if let g = given, let d = givenDay, d >= m.day, d < m.day.adding(days: 7), plausible(d) { return .some(g) }
            } else if let r = reading, r.candidates.count == 1 {
                return .some(moment(r.candidates[0]))
            } else if let r = reading, r.candidates.count > 1 {
                questions.append(DateQuestion(op: index, field: field, phrase: words, candidates: r.candidates))
                return nil
            } else if let g = given, givenDay == nil || plausible(givenDay) {
                return .some(g)  // not in any table: the model's value, if plausible
            }
            questions.append(DateQuestion(op: index, field: field, phrase: words, candidates: []))
            return nil
        }
        func when(given: When) -> When?? {
            // "on buçuğa kadar", "until 10:30": a clock time that ends something is not when it happens.
            if let words = op.said[.when], let r = dates.resolve(words, now: now), r.isDeadline, r.candidates.contains(where: { $0.time != nil }) {
                questions.append(DateQuestion(op: index, field: .when, phrase: words, candidates: []))
                return nil
            }
            let g: When? = given == .none ? nil : given
            guard let v = settle(.when, given: g, givenDay: g?.day, week: { _ in nil },
                                 from: { m in m.time.map { .time(m.day, $0) } ?? .day(m.day, part: m.part) }) else { return nil }
            return .some(v ?? When.none)
        }
        func deadline(given: Deadline?) -> Deadline?? {
            settle(.deadline, given: given, givenDay: given?.day, week: { Deadline(day: $0.day.adding(days: 6)) },
                   from: { Deadline(day: $0.day, time: $0.time) })
        }

        var out = op
        switch op.action {
        case .add(var n):
            if let w = when(given: n.when) { n.when = w! } else {
                if n.kind == .fixed { return (nil, questions) }
                n.when = .none
            }
            // A spoken range ("13'ten 15'e kadar"): end minus start wins over the minutes the model sent.
            if case .time(_, let start) = n.when, let words = op.said[.when], let end = dates.resolve(words, now: now)?.end {
                let length = (end.minutes - start.minutes + 1440) % 1440
                if length > 0 { n.minutes = length }
            }
            if let d = deadline(given: n.deadline) { n.deadline = d } else { n.deadline = nil }
            out.action = .add(n)
        case .edit(let id, var p):
            if op.said[.deadline] != nil {
                let given: Deadline? = if case .set(let d) = p.deadline { d } else { nil }
                if let d = deadline(given: given) { p.deadline = d.map(Patch.set) ?? .clear } else { p.deadline = .unchanged }
            }
            out.action = .edit(id, p)
        case .move(let id, let w):
            guard let resolved = when(given: w) else { return (nil, questions) }
            out.action = .move(id, resolved!)
        default:
            break
        }
        out.said = [:]
        return (out, questions)
    }

    /// Re-plans every open work, nearest deadline first (for example when the app opens on a new day).
    public static func settle(_ state: OffloadState, now: Now, settings: DaySettings = .init()) -> OffloadState {
        // Works without a deadline come first: re-planning removes their shares, freeing the days.
        let works = state.things.filter { $0.state == .open && $0.work != nil }
            .sorted { ($0.deadline.map { $0.day } ?? Day(ordinal: Int.min / 4), $0.id) < ($1.deadline.map { $0.day } ?? Day(ordinal: Int.min / 4), $1.id) }
        return works.reduce(state) { replan($1.id, in: $0, now: now, settings: settings) }
    }

    /// Re-plans one work over the days from today (or tomorrow, once today's share is closed) to its deadline.
    public static func replan(_ id: ThingID, in state: OffloadState, now: Now, settings: DaySettings = .init()) -> OffloadState {
        guard var t = state[id], t.state == .open, var w = t.work else { return state }
        let today = now.day
        let start = (w.share(on: today).map { $0.status == .open } ?? true) ? today : today.adding(days: 1)
        // A day picked ahead starts the plan there; a picked day that passed is today.
        let from = max(start, t.pickedFor ?? start)
        // No deadline: only a picked day is planned, as one share. A far deadline is planned over the next `planningDays` only.
        let last = t.deadline.map { min($0.day, from.adding(days: planningDays - 1)) } ?? (t.pickedFor != nil ? from : nil)
        let window = last.map { from <= $0 ? (0...from.days(until: $0)).map { from.adding(days: $0) } : [] } ?? []
        let deadline = t.deadline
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
            if let d = when.day, today.days(until: d) > horizonDays { throw OpError.dayTooFar(d) }
        }
        func checkDeadline(_ d: Deadline?) throws {
            if let d, abs(today.days(until: d.day)) > horizonDays { throw OpError.dayTooFar(d.day) }
        }
        func checkMinutes(_ m: Int?) throws {
            if let m, !(1...1440).contains(m) { throw OpError.badAmount(Double(m)) }
        }
        func checkRemind(_ m: Int?) throws {
            if let m, !(-1...1440).contains(m) { throw OpError.badAmount(Double(m)) }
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
        /// Where a thing said to come after `earlier` goes: the end of that run, so every thing has one later
        /// thing at most. Only open plain things are in an order; `id` is the thing being placed, nil for a new one.
        func ordered(after earlier: ThingID, _ id: ThingID?) throws -> ThingID {
            let e = try open(earlier)
            if e.kind == .fixed { throw OpError.notForFixedEntry("order") }
            guard let id else { return Order.tail(of: earlier, in: s) }
            var seen: Set<ThingID> = []
            var up: ThingID? = earlier
            while let u = up, seen.insert(u).inserted {
                if u == id { throw OpError.afterItself(id) }
                up = s[u]?.after
            }
            var without = s
            without[id]?.after = nil
            return Order.tail(of: earlier, in: without)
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
            let (when, picked) = n.kind == .fixed ? (n.when, nil) : split(n.when)
            if measured, when != .none { throw OpError.workHasNoDay }
            if let h = n.hours, !validHours(h) { throw OpError.badAmount(h) }
            if n.kind != .fixed, case .weekly = n.when { throw OpError.notForFixedEntry("weekly") }
            if n.steps.count > Limits.maxSteps { throw OpError.badAmount(Double(n.steps.count)) }
            try checkDeadline(n.deadline)
            try checkMinutes(n.minutes)
            try checkRemind(n.remindMinutes)
            if n.kind == .fixed, n.after != nil { throw OpError.notForFixedEntry("order") }
            let after = try n.after.map { try ordered(after: $0, nil) }
            var id: ThingID
            repeat {
                id = ThingID("n\(s.nextNumber)")
                s.nextNumber += 1
            } while s[id] != nil
            let w = measured ? Work(unit: n.hours != nil ? .hours : .steps, total: n.hours ?? Double(n.steps.count), stepNames: n.steps) : nil
            s.things.append(Thing(id: id, title: n.title, area: n.area ?? .myself, group: n.group, kind: n.kind, when: when,
                                  deadline: n.deadline, pickedFor: picked, minutes: n.minutes, note: n.note, source: source, work: w,
                                  remindMinutes: n.remindMinutes, after: after))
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
            t.remindMinutes = p.remind.apply(to: t.remindMinutes)
            try checkMinutes(t.minutes)
            try checkRemind(t.remindMinutes)
            if case .set(let d) = p.deadline { try checkDeadline(d) }
            if t.kind == .fixed, t.deadline != nil { throw OpError.notForFixedEntry("deadline") }
            switch p.after {
            case .unchanged: break
            case .clear: t.after = nil
            case .set(let earlier):
                if t.kind == .fixed { throw OpError.notForFixedEntry("order") }
                t.after = try ordered(after: earlier, id)
            }
            if let h = p.hours {
                if t.kind == .fixed { throw OpError.notForFixedEntry("measure") }
                guard validHours(h) else { throw OpError.badAmount(h) }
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
            guard amount > 0, amount <= Limits.maxHours, isMultiple(amount, of: w.unit.granule) else { throw OpError.badAmount(amount) }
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
                if let p = t.pickedFor, p <= today { t.pickedFor = today.adding(days: 1) }
                return store(t, replan: true)
            }
            if let p = t.pickedFor, p <= today {
                t.pickedFor = today.adding(days: 1)
                return store(t, replan: false)
            }
            switch t.when {
            // `<=`: a time or part of day that passed on an earlier day is on today too (`DayView.things`).
            case .day(let d, let part) where d <= today: t.when = .day(today.adding(days: 1), part: part)
            case .time(let d, let time) where d <= today: t.when = .time(today.adding(days: 1), time)
            default: throw OpError.notOnToday(id)
            }
            store(t, replan: false)

        case .move(let id, let when):
            var t = try open(id)
            if t.kind == .fixed, case .day = when { throw OpError.notForFixedEntry("no time") }
            if t.kind == .fixed, when == .none { throw OpError.notForFixedEntry("no time") }
            if t.kind != .fixed, case .weekly = when { throw OpError.notForFixedEntry("weekly") }
            let (moved, picked) = t.kind == .fixed ? (when, nil) : split(when)
            // A work can be picked for a day, never given a time.
            if t.work != nil, moved != .none { throw OpError.isAWork(id) }
            try checkDay(when)
            t.when = moved
            t.pickedFor = picked
            store(t, replan: t.work != nil)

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

    /// Days ahead a day or deadline may lie at all.
    public static let horizonDays = 3660
    /// Days a work is planned over at most (a far deadline is planned again as days pass).
    public static let planningDays = 120

    /// A thing's bare day (no time, no part) is the day it is picked for; `when` keeps the rest.
    private static func split(_ w: When) -> (When, Day?) {
        if case .day(let d, nil) = w { return (.none, d) }
        return (w, nil)
    }

    private static func validHours(_ h: Double) -> Bool { h > 0 && h <= Limits.maxHours && isMultiple(h, of: 0.5) }

    private static func isMultiple(_ x: Double, of g: Double) -> Bool {
        let q = x / g
        return abs(q - q.rounded()) < 1e-9
    }

    private static let praise = ["harika", "aferin", "süper", "tebrik", "bravo", "mükemmel", "helal"]

    /// The bot's line: one short sentence, no exclamation mark, no praise (CLAUDE.md, tech note).
    /// `maxSentences` is 1 for the capture line and 2 for the assistant's turns.
    public static func checkSay(_ text: String, maxSentences: Int = 1, maxCharacters: Int = 140) throws {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty, t.count <= maxCharacters, !t.contains("!") else { throw OpError.badSay(text) }
        let lower = t.lowercased()
        if praise.contains(where: lower.contains) { throw OpError.badSay(text) }
        // A sentence end followed by more words starts another sentence.
        let chars = Array(t)
        var sentences = 1
        for (i, c) in chars.enumerated() where ".?…".contains(c) && i + 2 < chars.count {
            if chars[i + 1] == " ", chars[i + 2].isLetter { sentences += 1 }
        }
        if sentences > maxSentences { throw OpError.badSay(text) }
    }
}
