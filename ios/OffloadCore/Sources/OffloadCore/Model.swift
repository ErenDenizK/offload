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
    public var when: When
    public var deadline: Deadline?
    /// Length of a timed entry; nil means `DaySettings.defaultEntryMinutes`.
    public var minutes: Int?
    public var note: String?
    /// The utterance this thing was captured from.
    public var source: String?
    /// Present when the thing has a measure (hours or steps).
    public var work: Work?
    /// The day it was closed (done or dropped); the history is read from this.
    public var closedOn: Day?

    public init(id: ThingID, title: String, area: Area = .myself, group: String? = nil, kind: Kind = .thing,
                state: ThingState = .open, when: When = .none, deadline: Deadline? = nil, minutes: Int? = nil,
                note: String? = nil, source: String? = nil, work: Work? = nil, closedOn: Day? = nil) {
        self.id = id
        self.title = title
        self.area = area
        self.group = group
        self.kind = kind
        self.state = state
        self.when = when
        self.deadline = deadline
        self.minutes = minutes
        self.note = note
        self.source = source
        self.work = work
        self.closedOn = closedOn
    }
}

/// Everything the app holds. Things keep their capture order.
public struct OffloadState: Hashable, Codable, Sendable {
    public var things: [Thing]
    /// Counter for new ids ("n1", "n2", ...), so ids are deterministic.
    public var nextNumber: Int

    public init(things: [Thing] = [], nextNumber: Int = 1) {
        self.things = things
        self.nextNumber = nextNumber
    }

    public subscript(id: ThingID) -> Thing? {
        get { things.first { $0.id == id } }
        set {
            guard let i = things.firstIndex(where: { $0.id == id }) else { return }
            if let newValue { things[i] = newValue } else { things.remove(at: i) }
        }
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

    public init(dayStart: ClockTime = ClockTime(hour: 8, minute: 0)!, dayEnd: ClockTime = ClockTime(hour: 23, minute: 0)!,
                maxWorkHoursPerDay: Double = 6, defaultEntryMinutes: Int = 60, minGapMinutes: Int = 30, fullDayThings: Int = 6) {
        self.dayStart = dayStart
        self.dayEnd = dayEnd
        self.maxWorkHoursPerDay = maxWorkHoursPerDay
        self.defaultEntryMinutes = defaultEntryMinutes
        self.minGapMinutes = minGapMinutes
        self.fullDayThings = fullDayThings
    }
}
