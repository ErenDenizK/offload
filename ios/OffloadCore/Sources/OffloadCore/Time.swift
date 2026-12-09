import Foundation

/// A calendar day with no time zone attached ("2026-11-28").
/// Day arithmetic is plain civil-date math, so it never depends on a device setting.
public struct Day: Hashable, Comparable, Sendable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    /// Returns nil for a date that does not exist (2026-02-30).
    public init?(year: Int, month: Int, day: Int) {
        guard (1...12).contains(month), day >= 1, day <= Day.length(ofMonth: month, year: year) else { return nil }
        self.year = year
        self.month = month
        self.day = day
    }

    /// Strict ISO form: exactly "YYYY-MM-DD".
    public init?(iso: String) {
        let parts = iso.split(separator: "-", omittingEmptySubsequences: false)
        guard iso.count == 10, parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              parts.allSatisfy({ $0.allSatisfy(\.isASCII) && $0.allSatisfy(\.isNumber) }),
              let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]) else { return nil }
        self.init(year: y, month: m, day: d)
    }

    public var iso: String { String(format: "%04d-%02d-%02d", year, month, day) }
    public var description: String { iso }

    /// Days since 1970-01-01 (Howard Hinnant's days_from_civil).
    public var ordinal: Int {
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let mp = (month + 9) % 12
        let doy = (153 * mp + 2) / 5 + day - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146097 + doe - 719468
    }

    public init(ordinal z0: Int) {
        let z = z0 + 719468
        let era = (z >= 0 ? z : z - 146096) / 146097
        let doe = z - era * 146097
        let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
        let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
        let mp = (5 * doy + 2) / 153
        let d = doy - (153 * mp + 2) / 5 + 1
        let m = mp < 10 ? mp + 3 : mp - 9
        self.year = yoe + era * 400 + (m <= 2 ? 1 : 0)
        self.month = m
        self.day = d
    }

    public func adding(days n: Int) -> Day { Day(ordinal: ordinal + n) }
    public func days(until other: Day) -> Int { other.ordinal - ordinal }

    /// The week starts on Monday.
    public var weekday: Weekday { Weekday.allCases[((ordinal + 3) % 7 + 7) % 7] }

    /// Monday of this day's week.
    public var weekStart: Day { adding(days: -weekday.index) }

    public static func < (a: Day, b: Day) -> Bool { a.ordinal < b.ordinal }

    static func length(ofMonth m: Int, year y: Int) -> Int {
        switch m {
        case 2: return (y % 4 == 0 && y % 100 != 0) || y % 400 == 0 ? 29 : 28
        case 4, 6, 9, 11: return 30
        default: return 31
        }
    }
}

extension Day: Codable {
    public init(from decoder: Decoder) throws {
        let s = try decoder.singleValueContainer().decode(String.self)
        guard let d = Day(iso: s) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "bad day \(s)"))
        }
        self = d
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(iso)
    }
}

public enum Weekday: String, CaseIterable, Codable, Sendable {
    case mon, tue, wed, thu, fri, sat, sun
    /// 0 = Monday.
    public var index: Int { Weekday.allCases.firstIndex(of: self)! }
}

/// A wall-clock time of day, minute precision ("19:00").
public struct ClockTime: Hashable, Comparable, Sendable, CustomStringConvertible {
    /// Minutes since midnight, 0...1439.
    public let minutes: Int

    public init?(hour: Int, minute: Int) {
        guard (0...23).contains(hour), (0...59).contains(minute) else { return nil }
        minutes = hour * 60 + minute
    }

    /// Strict "HH:MM".
    public init?(hhmm: String) {
        let p = hhmm.split(separator: ":", omittingEmptySubsequences: false)
        guard hhmm.count == 5, p.count == 2, p[0].count == 2, p[1].count == 2,
              p.allSatisfy({ $0.allSatisfy(\.isASCII) && $0.allSatisfy(\.isNumber) }),
              let h = Int(p[0]), let m = Int(p[1]) else { return nil }
        self.init(hour: h, minute: m)
    }

    public var hour: Int { minutes / 60 }
    public var minute: Int { minutes % 60 }
    public var hhmm: String { String(format: "%02d:%02d", hour, minute) }
    public var description: String { hhmm }
    public static func < (a: ClockTime, b: ClockTime) -> Bool { a.minutes < b.minutes }
}

extension ClockTime: Codable {
    public init(from decoder: Decoder) throws {
        let s = try decoder.singleValueContainer().decode(String.self)
        guard let t = ClockTime(hhmm: s) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "bad time \(s)"))
        }
        self = t
    }
    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(hhmm)
    }
}

/// "Now" as the user lives it: a local day and a local time. Every function in the core takes
/// this instead of reading the system clock, so results are deterministic.
public struct Now: Hashable, Sendable {
    public let day: Day
    public let time: ClockTime

    public init(day: Day, time: ClockTime) {
        self.day = day
        self.time = time
    }

    /// Converts an instant with an injected calendar (see `Calendar.offload`).
    public init(_ date: Date, calendar: Calendar = .offload) {
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        day = Day(year: c.year!, month: c.month!, day: c.day!)!
        time = ClockTime(hour: c.hour!, minute: c.minute!)!
    }
}

extension Calendar {
    /// Gregorian, Europe/Istanbul, week starting Monday: the default wherever no zone is passed in
    /// (tests, eval cases). The app passes the device's zone with `offload(in:)`.
    public static var offload: Calendar { offload(in: TimeZone(identifier: "Europe/Istanbul")!) }

    /// Gregorian in `zone`, week starting Monday. Things are stored as a calendar day and a wall-clock
    /// time with no zone, so a zone only decides which instant is "now" and when a reminder fires:
    /// "yarın 11'de" stays 11:00 on the clock wherever he is when the day comes.
    public static func offload(in zone: TimeZone) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = zone
        c.firstWeekday = 2
        return c
    }
}
