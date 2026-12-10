import Foundation

public struct ThingID: RawRepresentable, Hashable, Comparable, Codable, Sendable, ExpressibleByStringLiteral, CustomStringConvertible {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(_ raw: String) { rawValue = raw }
    public init(stringLiteral value: String) { rawValue = value }
    public var description: String { rawValue }
    public static func < (a: ThingID, b: ThingID) -> Bool { a.rawValue < b.rawValue }

    public init(from decoder: Decoder) throws { rawValue = try decoder.singleValueContainer().decode(String.self) }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(rawValue)
    }
}

/// Every thing belongs to one area; the area gives the mark its shape and colour (SPEC pass 5).
/// The Turkish names live in the UI, not here.
public enum Area: String, CaseIterable, Codable, Sendable {
    case school, official, home, work, myself, social
}

/// A thing is something to do (ticked) or a fixed entry held by the world (it passes, never ticked).
public enum Kind: String, Codable, Sendable {
    case thing, fixed
}

/// There is no "overdue" and no "late": a passed deadline is a fact about the deadline, not a state.
public enum ThingState: String, Codable, Sendable {
    case open, done, dropped
}

public enum PartOfDay: String, CaseIterable, Codable, Sendable {
    case morning, noon, afternoon, evening, night
}

/// When the thing happens or is planned. A deadline is separate ("pazara kadar" is a deadline, not a day).
public enum When: Hashable, Codable, Sendable {
    case none
    case day(Day, part: PartOfDay?)
    case time(Day, ClockTime)
    /// Only for fixed entries (a class every Tuesday at 10:00).
    case weekly(Weekday, ClockTime)

    public var day: Day? {
        switch self {
        case .day(let d, _), .time(let d, _): return d
        case .none, .weekly: return nil
        }
    }

    /// The clock time this entry starts at on `day`, if it is a timed entry on that day.
    public func start(on d: Day) -> ClockTime? {
        switch self {
        case .time(let day, let t) where day == d: return t
        case .weekly(let w, let t) where w == d.weekday: return t
        default: return nil
        }
    }
}

public struct Deadline: Hashable, Codable, Sendable {
    public var day: Day
    public var time: ClockTime?
    public init(day: Day, time: ClockTime? = nil) {
        self.day = day
        self.time = time
    }
}

/// One counter per work: hours, or steps. Step names may still name the shares of an hours work.
public enum WorkUnit: String, Codable, Sendable {
    case hours, steps
    /// The smallest share: half an hour, or one step.
    public var granule: Double { self == .hours ? 0.5 : 1 }
}

public enum ShareStatus: String, Codable, Sendable {
    /// Planned and not yet closed.
    case open
    /// Closed by the mark, "Bitti" or "Daha az yaptım".
    case closed
    /// "Bugün değil": its amount moved to other days.
    case skipped
}

/// One day's share of a work.
public struct Share: Hashable, Codable, Sendable {
    public var day: Day
    /// Planned amount, in the work's unit.
    public var amount: Double
    /// Amount the user said was done on that day.
    public var done: Double
    public var status: ShareStatus

    public init(day: Day, amount: Double, done: Double = 0, status: ShareStatus = .open) {
        self.day = day
        self.amount = amount
        self.done = done
        self.status = status
    }
}

public struct Work: Hashable, Codable, Sendable {
    public var unit: WorkUnit
    /// Whole size in the unit (hours, or the number of steps).
    public var total: Double
    public var stepNames: [String]
    /// Sorted by day, at most one per day.
    public var shares: [Share]

    public init(unit: WorkUnit, total: Double, stepNames: [String] = [], shares: [Share] = []) {
        self.unit = unit
        self.total = total
        self.stepNames = stepNames
        self.shares = shares
    }

    public var done: Double { shares.reduce(0) { $0 + $1.done } }
    public var remaining: Double { max(0, total - done) }
    public func share(on day: Day) -> Share? { shares.first { $0.day == day } }

    /// What is left that no open share from `day` on holds: a plain amount the bot can talk about
    /// ("Yetiştiğim kadar / Yeni tarih / Bırak"), never a "behind" state.
    public func unplaced(from day: Day) -> Double {
        max(0, remaining - shares.filter { $0.status == .open && $0.day >= day }.reduce(0) { $0 + $1.amount })
    }

    /// The step a day's share is named after: the first step not covered by the days before it
    /// (what was done on closed days, what is planned on open ones).
    public func stepName(on day: Day) -> String? {
        guard !stepNames.isEmpty else { return nil }
        let before = shares.filter { $0.day < day }.reduce(0) { $0 + ($1.status == .open ? $1.amount : $1.done) }
        let fraction = total > 0 ? before / total : 0
        let index = min(stepNames.count - 1, Int(fraction * Double(stepNames.count)))
        return stepNames[index]
    }
}

public struct Thing: Identifiable, Hashable, Codable, Sendable {
    public var id: ThingID
    public var title: String
    public var area: Area
    /// A group by meaning, named by the bot ("Alışveriş"). Groups themselves are derived, never stored.
    public var group: String?
    public var kind: Kind
    public var state: ThingState
    /// Times, parts of day and repeats. A bare day is `pickedFor`.
    public var when: When
    public var deadline: Deadline?
    /// The day he chose for it without a time ("bugün", or "bugün değil" moving it on); not a deadline.
    /// A picked day that passed rolls into today as a fact, never an overdue state.
    public var pickedFor: Day?
    /// Length of a timed entry; nil means `DaySettings.defaultEntryMinutes`.
    public var minutes: Int?
    public var note: String?
    /// The utterance this thing was captured from.
    public var source: String?
    /// Present when the thing has a measure (hours or steps).
    public var work: Work?
    /// The day it was closed (done or dropped); the history is read from this.
    public var closedOn: Day?
    /// His own choice of reminder for this thing: nil is the default, 0 at its hour, -1 never,
    /// otherwise this many minutes before (decision log §74).
    public var remindMinutes: Int?
    /// The thing he said this one comes after ("önce X, sonra Y": Y's `after` is X). Order only: it sets no
    /// day and holds nothing back. Read it through `Order`, which skips closed things (decision log §93).
    public var after: ThingID?

    public init(id: ThingID, title: String, area: Area = .myself, group: String? = nil, kind: Kind = .thing,
                state: ThingState = .open, when: When = .none, deadline: Deadline? = nil, pickedFor: Day? = nil, minutes: Int? = nil,
                note: String? = nil, source: String? = nil, work: Work? = nil, closedOn: Day? = nil, remindMinutes: Int? = nil,
                after: ThingID? = nil) {
        self.id = id
        self.title = title
        self.area = area
        self.group = group
        self.kind = kind
        self.state = state
        self.when = when
        self.deadline = deadline
        self.pickedFor = pickedFor
        self.minutes = minutes
        self.note = note
        self.source = source
        self.work = work
        self.closedOn = closedOn
        self.remindMinutes = remindMinutes
        self.after = after
    }

    /// The day or time as operations write it: a picked day reads as a day without a part.
    public var schedule: When { pickedFor.map { .day($0, part: nil) } ?? when }
}

extension Thing {
    /// As synthesized, except that a reminder choice that cannot be read falls back to the default
    /// instead of making the whole file unreadable.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(ThingID.self, forKey: .id)
        title = try c.decode(String.self, forKey: .title)
        area = try c.decode(Area.self, forKey: .area)
        group = try c.decodeIfPresent(String.self, forKey: .group)
        kind = try c.decode(Kind.self, forKey: .kind)
        state = try c.decode(ThingState.self, forKey: .state)
        when = try c.decode(When.self, forKey: .when)
        deadline = try c.decodeIfPresent(Deadline.self, forKey: .deadline)
        pickedFor = try c.decodeIfPresent(Day.self, forKey: .pickedFor)
        minutes = try c.decodeIfPresent(Int.self, forKey: .minutes)
        note = try c.decodeIfPresent(String.self, forKey: .note)
        source = try c.decodeIfPresent(String.self, forKey: .source)
        work = try c.decodeIfPresent(Work.self, forKey: .work)
        closedOn = try c.decodeIfPresent(Day.self, forKey: .closedOn)
        remindMinutes = (try? c.decodeIfPresent(Int.self, forKey: .remindMinutes)) ?? nil
        after = try c.decodeIfPresent(ThingID.self, forKey: .after)
    }
}

/// Everything the app holds. Things keep their capture order.
public struct OffloadState: Hashable, Sendable {
    /// The stored format's version. Bump it and add a step to `migrations` when the format changes.
    public static let currentVersion = 2

    public var things: [Thing]
    /// Counter for new ids ("n1", "n2", ...), so ids are deterministic.
    public var nextNumber: Int
    /// Utterance ids already applied, oldest first, so a retried batch is not applied twice.
    public var appliedUtterances: [String]

    public init(things: [Thing] = [], nextNumber: Int = 1, appliedUtterances: [String] = []) {
        self.things = things
        self.nextNumber = nextNumber
        self.appliedUtterances = appliedUtterances
    }

    public subscript(id: ThingID) -> Thing? {
        get { things.first { $0.id == id } }
        set {
            guard let i = things.firstIndex(where: { $0.id == id }) else { return }
            if let newValue { things[i] = newValue } else { things.remove(at: i) }
        }
    }
}

public enum StateDecodingError: Error, Hashable, Sendable {
    /// Written by a newer app; never guessed at, so nothing is lost by reading it wrongly.
    case newerVersion(Int)
    case noMigration(from: Int)
}

extension OffloadState: Codable {
    /// Step `n` turns stored version `n` into version `n + 1`, on the raw JSON. Version 1 is the first
    /// format (also data written before the version field existed).
    public typealias Migration = @Sendable (JSONValue) throws -> JSONValue
    public static let migrations: [Int: Migration] = [1: pickDays]

    /// 1 → 2: a thing's bare day (no time, no part) becomes `pickedFor`; everything else is kept as it was.
    static let pickDays: Migration = { raw in
        guard case .object(var o) = raw, case .array(let things)? = o["things"] else { return raw }
        o["things"] = .array(things.map { item in
            guard case .object(var t) = item, t["kind"] != .string("fixed"), case .object(let w)? = t["when"],
                  case .object(let d)? = w["day"], d.keys.sorted() == ["_0"], let day = d["_0"] else { return item }
            t["when"] = .object(["none": .object([:])])
            t["pickedFor"] = day
            return .object(t)
        })
        return .object(o)
    }

    /// Runs the migration steps from `version` up to `target` (the hook the app runs on every load).
    public static func migrate(_ raw: JSONValue, from version: Int, to target: Int = currentVersion,
                               steps: [Int: Migration] = migrations) throws -> JSONValue {
        guard version <= target else { throw StateDecodingError.newerVersion(version) }
        var value = raw
        for v in version..<target {
            guard let step = steps[v] else { throw StateDecodingError.noMigration(from: v) }
            value = try step(value)
        }
        return value
    }

    private enum Key: String, CodingKey { case version, things, nextNumber, appliedUtterances }

    private struct Stored: Decodable {
        var things: [Thing]
        var nextNumber: Int
        var appliedUtterances: [String]?
    }

    public init(from decoder: Decoder) throws {
        let raw = try JSONValue(from: decoder)
        var version = 1
        if case .object(let o) = raw, case .number(let n)? = o["version"] {
            guard n.rounded() == n, n >= 1, n < 1_000_000 else { throw StateDecodingError.newerVersion(Int.max) }
            version = Int(n)
        }
        let current = try Self.migrate(raw, from: version)
        let stored = try JSONDecoder().decode(Stored.self, from: try JSONEncoder().encode(current))
        self.init(things: Order.cleaned(stored.things), nextNumber: stored.nextNumber, appliedUtterances: stored.appliedUtterances ?? [])
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: Key.self)
        try c.encode(Self.currentVersion, forKey: .version)
        try c.encode(things, forKey: .things)
        try c.encode(nextNumber, forKey: .nextNumber)
        try c.encode(appliedUtterances, forKey: .appliedUtterances)
    }
}

/// Tunable assumptions about a day. Defaults are ASSUMED (see README).
public struct DaySettings: Hashable, Sendable {
    public var dayStart: ClockTime
    public var dayEnd: ClockTime
    public var maxWorkHoursPerDay: Double
    public var defaultEntryMinutes: Int
    public var minGapMinutes: Int
    /// More than this many things on you today makes a full day (SPEC: "more than six").
    public var fullDayThings: Int
    /// The header's night window: from `nightStart` until `nightEnd` it talks about the coming day.
    public var nightStart: ClockTime
    public var nightEnd: ClockTime

    public init(dayStart: ClockTime = ClockTime(hour: 8, minute: 0)!, dayEnd: ClockTime = ClockTime(hour: 23, minute: 0)!,
                maxWorkHoursPerDay: Double = 6, defaultEntryMinutes: Int = 60, minGapMinutes: Int = 30, fullDayThings: Int = 6,
                nightStart: ClockTime = ClockTime(hour: 22, minute: 0)!, nightEnd: ClockTime = ClockTime(hour: 4, minute: 0)!) {
        self.dayStart = dayStart
        self.dayEnd = dayEnd
        self.maxWorkHoursPerDay = maxWorkHoursPerDay
        self.defaultEntryMinutes = defaultEntryMinutes
        self.minGapMinutes = minGapMinutes
        self.fullDayThings = fullDayThings
        self.nightStart = nightStart
        self.nightEnd = nightEnd
    }
}
