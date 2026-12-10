import Foundation

/// A field change in `edit`: absent leaves it, null clears it, a value sets it.
public enum Patch<Value: Hashable & Sendable>: Hashable, Sendable {
    case unchanged, clear, set(Value)

    func apply(to old: Value?) -> Value? {
        switch self {
        case .unchanged: return old
        case .clear: return nil
        case .set(let v): return v
        }
    }
}

public struct NewThing: Hashable, Sendable {
    public var title: String
    public var kind: Kind = .thing
    public var area: Area?
    public var group: String?
    public var when: When = .none
    public var deadline: Deadline?
    public var minutes: Int?
    public var note: String?
    public var hours: Double?
    public var steps: [String] = []
    /// His reminder choice (`Thing.remindMinutes`), only when he spoke about being told.
    public var remindMinutes: Int?
    /// The thing he said this one comes after (`Thing.after`).
    public var after: ThingID?

    public init(title: String, kind: Kind = .thing, area: Area? = nil, group: String? = nil, when: When = .none,
                deadline: Deadline? = nil, minutes: Int? = nil, note: String? = nil, hours: Double? = nil, steps: [String] = [],
                remindMinutes: Int? = nil, after: ThingID? = nil) {
        self.title = title
        self.kind = kind
        self.area = area
        self.group = group
        self.when = when
        self.deadline = deadline
        self.minutes = minutes
        self.note = note
        self.hours = hours
        self.steps = steps
        self.remindMinutes = remindMinutes
        self.after = after
    }
}

public struct ThingPatch: Hashable, Sendable {
    public var title: String?
    public var area: Area?
    public var group: Patch<String> = .unchanged
    public var note: Patch<String> = .unchanged
    public var deadline: Patch<Deadline> = .unchanged
    public var minutes: Patch<Int> = .unchanged
    /// Sets the size of a work in hours (turns a small thing into a work).
    public var hours: Double?
    /// His reminder choice (`Thing.remindMinutes`); clear goes back to the default.
    public var remind: Patch<Int> = .unchanged
    /// The thing this one comes after (`Thing.after`); clear takes it out of the order.
    public var after: Patch<ThingID> = .unchanged

    public init(title: String? = nil, area: Area? = nil, group: Patch<String> = .unchanged, note: Patch<String> = .unchanged,
                deadline: Patch<Deadline> = .unchanged, minutes: Patch<Int> = .unchanged, hours: Double? = nil, remind: Patch<Int> = .unchanged,
                after: Patch<ThingID> = .unchanged) {
        self.title = title
        self.area = area
        self.group = group
        self.note = note
        self.deadline = deadline
        self.minutes = minutes
        self.hours = hours
        self.remind = remind
        self.after = after
    }
}

/// The closed set of things the model may ask for. One utterance returns a list of these.
public enum Action: Hashable, Sendable {
    case add(NewThing)
    case edit(ThingID, ThingPatch)
    /// The mark: closes a small thing, or today's share of a work.
    case close(ThingID)
    /// "Daha az yaptım" / "Biraz daha yaptım" / "bir saat baktım": logs `amount` (the work's unit) today.
    case closePart(ThingID, amount: Double)
    /// "Bugün değil": the app picks where it goes.
    case notToday(ThingID)
    /// Move to a chosen day (`.day` or `.time`).
    case move(ThingID, When)
    case drop(ThingID)
    /// "Geri aç": reopens what is closed.
    case restore(ThingID)
    /// "Hepsi bitti".
    case closeWork(ThingID)
    /// The bot's one line.
    case say(String)
    /// "Anlamadım", optionally with a question and 2–4 choices.
    case unclear(question: String?, choices: [String])

    public var name: String {
        switch self {
        case .add: return "add"
        case .edit: return "edit"
        case .close: return "close"
        case .closePart: return "close_part"
        case .notToday: return "not_today"
        case .move: return "move"
        case .drop: return "drop"
        case .restore: return "restore"
        case .closeWork: return "close_work"
        case .say: return "say"
        case .unclear: return "unclear"
        }
    }

    /// The id the action refers to, if any.
    public var target: ThingID? {
        switch self {
        case .edit(let id, _), .close(let id), .closePart(let id, _), .notToday(let id), .move(let id, _),
             .drop(let id), .restore(let id), .closeWork(let id): return id
        case .add, .say, .unclear: return nil
        }
    }
}

/// A date field of an operation that may come as spoken words instead of (or beside) a value.
public enum DateField: String, Hashable, Codable, Sendable {
    /// `day` / `time` / `part` (add, move).
    case when
    /// `deadline` / `deadline_time` (add, edit).
    case deadline
    /// `remind_minutes` (add, edit): his words about being told, checked as his like the dates, never read by a table.
    case remind
}

/// An action plus the words it came from (used to draw the caught meaning).
public struct Op: Hashable, Sendable {
    public var action: Action
    public var span: String?
    /// Date words as said ("haftaya salı", "Friday 5 pm"), resolved by code in the reducer. When
    /// they resolve, they win over any value the model computed.
    public var said: [DateField: String]

    public init(_ action: Action, span: String? = nil, said: [DateField: String] = [:]) {
        self.action = action
        self.span = span
        self.said = said
    }
}

/// Upper bounds that keep every number the model sends inside what the planner can handle.
public enum Limits {
    public static let maxHours = 1000.0
    public static let maxSteps = 50
    public static let maxText = 500
}

public enum DecodeError: Error, Hashable, Sendable {
    case notJSON
    case notAnObject(at: String)
    case missingField(op: String, field: String)
    case unknownField(op: String, field: String)
    case wrongType(op: String, field: String, expected: String)
    case badValue(op: String, field: String, reason: String)
    case unknownOp(String)
    case tooLarge
    case tooDeep
    case duplicateKey(String)
}

/// The model's answer: `{"ops":[...]}`. Ops that fail to decode are reported, the rest are kept.
public struct DecodedBatch: Hashable, Sendable {
    public var ops: [Op]
    public var rejected: [Int: DecodeError]
}

public enum OpDecoder {
    /// Throws only when the envelope itself is unusable (not JSON, no `ops` array, extra keys).
    public static func decode(_ data: Data) throws -> DecodedBatch {
        let root: JSONValue
        switch JSONValue.read(data) {
        case .success(let v): root = v
        case .failure(.tooLarge): throw DecodeError.tooLarge
        case .failure(.tooDeep): throw DecodeError.tooDeep
        case .failure(.duplicateKey(let k)): throw DecodeError.duplicateKey(k)
        case .failure(.invalidUTF8), .failure(.syntax): throw DecodeError.notJSON
        }
        guard case .object(let o) = root else { throw DecodeError.notAnObject(at: "$") }
        if let extra = o.keys.sorted().first(where: { $0 != "ops" }) { throw DecodeError.unknownField(op: "$", field: extra) }
        guard let opsValue = o["ops"] else { throw DecodeError.missingField(op: "$", field: "ops") }
        guard case .array(let items) = opsValue else { throw DecodeError.wrongType(op: "$", field: "ops", expected: "array") }
        var ops: [Op] = []
        var rejected: [Int: DecodeError] = [:]
        for (i, item) in items.enumerated() {
            do { ops.append(try Op(json: item)) } catch let e as DecodeError { rejected[i] = e } catch { rejected[i] = .notJSON }
        }
        return DecodedBatch(ops: ops, rejected: rejected)
    }
}

// MARK: - Decoding one operation

private let fieldsByOp: [String: Set<String>] = [
    "add": ["title", "kind", "area", "group", "day", "time", "part", "weekly", "minutes", "deadline", "deadline_time", "note", "hours", "steps",
            "when_said", "deadline_said", "remind_minutes", "remind_said", "after"],
    "edit": ["id", "title", "area", "group", "note", "deadline", "deadline_time", "minutes", "hours", "deadline_said",
             "remind_minutes", "remind_said", "after"],
    "close": ["id"], "not_today": ["id"], "drop": ["id"], "restore": ["id"], "close_work": ["id"],
    "close_part": ["id", "amount"],
    "move": ["id", "day", "time", "part", "when_said"],
    "say": ["text"],
    "unclear": ["question", "choices"],
]

/// Reads fields of one op object and turns every problem into a `DecodeError`.
private struct Fields {
    let op: String
    let o: [String: JSONValue]

    func has(_ k: String) -> Bool { o[k] != nil }
    func isNull(_ k: String) -> Bool { o[k] == .null }

    func string(_ k: String, required: Bool = false) throws -> String? {
        switch o[k] {
        case nil: if required { throw DecodeError.missingField(op: op, field: k) }; return nil
        case .string(let s)?:
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            if t.isEmpty { throw DecodeError.badValue(op: op, field: k, reason: "empty") }
            if t.count > Limits.maxText { throw DecodeError.badValue(op: op, field: k, reason: "too long") }
            return t
        case let v?: throw DecodeError.wrongType(op: op, field: k, expected: "string, got \(v.typeName)")
        }
    }

    func number(_ k: String, required: Bool = false) throws -> Double? {
        switch o[k] {
        case nil: if required { throw DecodeError.missingField(op: op, field: k) }; return nil
        case .number(let n)?:
            guard n.isFinite, n > 0 else { throw DecodeError.badValue(op: op, field: k, reason: "must be > 0") }
            guard n <= Limits.maxHours * 60 else { throw DecodeError.badValue(op: op, field: k, reason: "too large") }
            return n
        case let v?: throw DecodeError.wrongType(op: op, field: k, expected: "number, got \(v.typeName)")
        }
    }

    func parsed<T>(_ k: String, required: Bool = false, _ make: (String) -> T?) throws -> T? {
        guard let s = try string(k, required: required) else { return nil }
        guard let v = make(s) else { throw DecodeError.badValue(op: op, field: k, reason: "'\(s)'") }
        return v
    }

    func id() throws -> ThingID { ThingID(try string("id", required: true)!) }
    func day(_ k: String, required: Bool = false) throws -> Day? { try parsed(k, required: required, Day.init(iso:)) }
    func time(_ k: String) throws -> ClockTime? { try parsed(k, ClockTime.init(hhmm:)) }
    func part() throws -> PartOfDay? { try parsed("part", PartOfDay.init(rawValue:)) }
    func area() throws -> Area? { try parsed("area", Area.init(rawValue:)) }

    func hours() throws -> Double? {
        guard let h = try number("hours") else { return nil }
        guard (h * 2).rounded() == h * 2 else { throw DecodeError.badValue(op: op, field: "hours", reason: "half hours only") }
        guard h <= Limits.maxHours else { throw DecodeError.badValue(op: op, field: "hours", reason: "too large") }
        return h
    }

    func minutes() throws -> Int? {
        guard let m = try number("minutes") else { return nil }
        guard m.rounded() == m, m <= 1440 else { throw DecodeError.badValue(op: op, field: "minutes", reason: "whole minutes up to 1440") }
        return Int(m)
    }

    /// -1 (never), 0 (at its hour) or whole minutes before, up to a day.
    func remind() throws -> Int? {
        switch o["remind_minutes"] {
        case nil: return nil
        case .number(let n)?:
            guard n.rounded() == n, (-1...1440).contains(n) else {
                throw DecodeError.badValue(op: op, field: "remind_minutes", reason: "-1 (never), 0 (at its hour) or whole minutes up to 1440")
            }
            return Int(n)
        case let v?: throw DecodeError.wrongType(op: op, field: "remind_minutes", expected: "number, got \(v.typeName)")
        }
    }

    func strings(_ k: String) throws -> [String] {
        switch o[k] {
        case nil: return []
        case .array(let a)?:
            if a.count > Limits.maxSteps { throw DecodeError.badValue(op: op, field: k, reason: "too many") }
            return try a.map {
                guard case .string(let s) = $0 else { throw DecodeError.wrongType(op: op, field: k, expected: "array of strings") }
                let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
                if t.isEmpty || t.count > Limits.maxText { throw DecodeError.badValue(op: op, field: k, reason: "empty or too long item") }
                return t
            }
        case let v?: throw DecodeError.wrongType(op: op, field: k, expected: "array, got \(v.typeName)")
        }
    }

    /// For `edit`: absent → unchanged, null → clear, value → set.
    func patch<T>(_ k: String, _ read: () throws -> T?) throws -> Patch<T> {
        if !has(k) { return .unchanged }
        if isNull(k) { return .clear }
        return .set(try read()!)
    }

    func when() throws -> When {
        let day = try day("day"), time = try time("time"), part = try part()
        let weekly = try parsed("weekly", Weekday.init(rawValue:))
        if part != nil && time != nil { throw DecodeError.badValue(op: op, field: "part", reason: "part and time together") }
        if let weekly {
            guard let time, day == nil, part == nil else { throw DecodeError.badValue(op: op, field: "weekly", reason: "needs time, no day or part") }
            return .weekly(weekly, time)
        }
        guard let day else {
            if time != nil || part != nil { throw DecodeError.badValue(op: op, field: "day", reason: "time or part without a day") }
            return .none
        }
        if let time { return .time(day, time) }
        return .day(day, part: part)
    }
}

extension Op {
    public init(json: JSONValue) throws {
        guard case .object(var o) = json else { throw DecodeError.notAnObject(at: "op") }
        guard case .string(let op)? = o["op"] else {
            throw o["op"] == nil ? DecodeError.missingField(op: "?", field: "op") : DecodeError.wrongType(op: "?", field: "op", expected: "string")
        }
        guard let allowed = fieldsByOp[op] else { throw DecodeError.unknownOp(op) }
        o["op"] = nil
        var span: String?
        if op != "say", case .string(let s)? = o["span"] { span = s; o["span"] = nil }
        if let extra = o.keys.sorted().first(where: { !allowed.contains($0) }) { throw DecodeError.unknownField(op: op, field: extra) }
        let f = Fields(op: op, o: o)
        var said: [DateField: String] = [:]
        for field in [DateField.when, .deadline, .remind] {
            let k = field.rawValue + "_said"
            if f.has(k), !f.isNull(k) { said[field] = try f.string(k) }
        }
        // A reminder choice is made only of his words about being told: the two come together.
        if f.has("remind_minutes"), said[.remind] == nil { throw DecodeError.badValue(op: op, field: "remind_minutes", reason: "send with remind_said") }
        if said[.remind] != nil, !f.has("remind_minutes") { throw DecodeError.badValue(op: op, field: "remind_said", reason: "send with remind_minutes") }
        // A null is only meaningful in `edit` (it clears a field).
        if op != "edit", let k = o.keys.sorted().first(where: { o[$0] == .null }) {
            throw DecodeError.wrongType(op: op, field: k, expected: "a value, not null")
        }

        let action: Action
        switch op {
        case "add":
            let kind = try f.parsed("kind", Kind.init(rawValue:)) ?? .thing
            let when = try f.when()
            if kind == .fixed, !hasTime(when), said[.when] == nil {
                throw DecodeError.badValue(op: op, field: "time", reason: "a fixed entry needs a time")
            }
            if isWeekly(when), kind != .fixed { throw DecodeError.badValue(op: op, field: "weekly", reason: "only fixed entries repeat") }
            let deadlineTime = try f.time("deadline_time")
            let deadline = try f.day("deadline").map { Deadline(day: $0, time: deadlineTime) }
            if deadlineTime != nil, deadline == nil { throw DecodeError.badValue(op: op, field: "deadline_time", reason: "without deadline") }
            action = .add(NewThing(title: try f.string("title", required: true)!, kind: kind, area: try f.area(),
                                   group: try f.string("group"), when: when, deadline: deadline, minutes: try f.minutes(),
                                   note: try f.string("note"), hours: try f.hours(), steps: try f.strings("steps"),
                                   remindMinutes: try f.remind(), after: try f.string("after").map { ThingID($0) }))
        case "edit":
            let id = try f.id()
            var p = ThingPatch(title: try f.string("title"), area: try f.area(), hours: try f.hours())
            p.group = try f.patch("group") { try f.string("group") }
            p.note = try f.patch("note") { try f.string("note") }
            p.minutes = try f.patch("minutes") { try f.minutes() }
            p.remind = try f.patch("remind_minutes") { try f.remind() }
            p.after = try f.patch("after") { try f.string("after").map { ThingID($0) } }
            let deadlineTime = f.isNull("deadline_time") ? nil : try f.time("deadline_time")
            p.deadline = try f.patch("deadline") { try f.day("deadline").map { Deadline(day: $0, time: deadlineTime) } }
            if f.has("deadline_time"), case .unchanged = p.deadline {
                throw DecodeError.badValue(op: op, field: "deadline_time", reason: "send with deadline")
            }
            action = .edit(id, p)
        case "close": action = .close(try f.id())
        case "not_today": action = .notToday(try f.id())
        case "drop": action = .drop(try f.id())
        case "restore": action = .restore(try f.id())
        case "close_work": action = .closeWork(try f.id())
        case "close_part": action = .closePart(try f.id(), amount: try f.number("amount", required: true)!)
        case "move":
            let id = try f.id()
            _ = try f.day("day", required: said[.when] == nil)
            action = .move(id, try f.when())
        case "say": action = .say(try f.string("text", required: true)!)
        default: // unclear
            let choices = try f.strings("choices")
            if !choices.isEmpty, !(2...4).contains(choices.count) {
                throw DecodeError.badValue(op: op, field: "choices", reason: "2 to 4 choices")
            }
            action = .unclear(question: try f.string("question"), choices: choices)
        }
        self.init(action, span: span, said: said)
    }
}

private func isWeekly(_ w: When) -> Bool { if case .weekly = w { return true } else { return false } }
private func hasTime(_ w: When) -> Bool {
    switch w {
    case .time, .weekly: return true
    case .none, .day: return false
    }
}

// MARK: - Encoding (the same wire form)

extension Op {
    public var json: JSONValue {
        var o: [String: JSONValue] = ["op": .string(action.name)]
        func put(_ k: String, _ v: String?) { if let v { o[k] = .string(v) } }
        func putWhen(_ w: When) {
            switch w {
            case .none: break
            case .day(let d, let p): put("day", d.iso); put("part", p?.rawValue)
            case .time(let d, let t): put("day", d.iso); put("time", t.hhmm)
            case .weekly(let w, let t): put("weekly", w.rawValue); put("time", t.hhmm)
            }
        }
        func putPatch<T>(_ k: String, _ p: Patch<T>, _ v: (T) -> JSONValue) {
            switch p {
            case .unchanged: break
            case .clear: o[k] = .null
            case .set(let x): o[k] = v(x)
            }
        }
        put("id", action.target?.rawValue)
        switch action {
        case .add(let n):
            put("title", n.title)
            if n.kind != .thing { put("kind", n.kind.rawValue) }
            put("area", n.area?.rawValue); put("group", n.group); put("note", n.note)
            putWhen(n.when)
            put("deadline", n.deadline?.day.iso); put("deadline_time", n.deadline?.time?.hhmm)
            if let m = n.minutes { o["minutes"] = .number(Double(m)) }
            if let h = n.hours { o["hours"] = .number(h) }
            if !n.steps.isEmpty { o["steps"] = .array(n.steps.map(JSONValue.string)) }
            if let r = n.remindMinutes { o["remind_minutes"] = .number(Double(r)) }
            put("after", n.after?.rawValue)
        case .edit(_, let p):
            put("title", p.title); put("area", p.area?.rawValue)
            if let h = p.hours { o["hours"] = .number(h) }
            putPatch("group", p.group) { .string($0) }
            putPatch("note", p.note) { .string($0) }
            putPatch("minutes", p.minutes) { .number(Double($0)) }
            putPatch("remind_minutes", p.remind) { .number(Double($0)) }
            putPatch("after", p.after) { .string($0.rawValue) }
            putPatch("deadline", p.deadline) { .string($0.day.iso) }
            if case .set(let d) = p.deadline, let t = d.time { put("deadline_time", t.hhmm) }
        case .closePart(_, let amount): o["amount"] = .number(amount)
        case .move(_, let w): putWhen(w)
        case .say(let text): put("text", text)
        case .unclear(let q, let choices):
            put("question", q)
            if !choices.isEmpty { o["choices"] = .array(choices.map(JSONValue.string)) }
        case .close, .notToday, .drop, .restore, .closeWork: break
        }
        put("span", span)
        for (field, words) in said { put(field.rawValue + "_said", words) }
        return .object(o)
    }
}

extension Op: Codable {
    public init(from decoder: Decoder) throws { try self.init(json: try JSONValue(from: decoder)) }
    public func encode(to encoder: Encoder) throws { try json.encode(to: encoder) }
}
