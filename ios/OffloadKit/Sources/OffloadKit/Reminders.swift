import Foundation
import OffloadCore

/// The reminder page's two choices (decision log §74): the switch and the default lead for fixed entries.
public struct ReminderSettings: Hashable, Codable, Sendable {
    /// The leads the page offers, in minutes ("15 dk", "30 dk", "1 saat").
    public static let leads = [15, 30, 60]

    /// "Saatli şeyleri hatırlat"; off plans nothing.
    public var enabled: Bool
    /// How long before a fixed entry its reminder comes, in minutes.
    public var leadMinutes: Int

    public init(enabled: Bool = true, leadMinutes: Int = 30) {
        self.enabled = enabled
        self.leadMinutes = leadMinutes
    }
}

/// What a reminder says, as a key with its arguments; the app's String Catalog gives the words
/// (as with `PlacedSummary`). Times are wall-clock times in Core's calendar.
public enum ReminderLine: Hashable, Sendable {
    /// One entry of a merged line: "14:00 Danışman".
    public struct Item: Hashable, Sendable {
        public var time: ClockTime
        public var title: String
        public init(time: ClockTime, title: String) {
            self.time = time
            self.title = title
        }
    }

    /// One deadline of the morning line: "Lab raporu bugün 23:59", "Burs formu yarın".
    public struct Due: Hashable, Sendable {
        public var title: String
        /// Due the day after the line's day (else due that day).
        public var tomorrow: Bool
        public var time: ClockTime?
        public init(title: String, tomorrow: Bool, time: ClockTime?) {
            self.title = title
            self.tomorrow = tomorrow
            self.time = time
        }
    }

    /// "19:00 Coffs, yarım saat sonra.": the entry's start, its title, and the lead in minutes.
    case before(time: ClockTime, title: String, minutes: Int)
    /// "Şimdi: Dişçiyi ara.": a thing at its hour.
    case now(title: String)
    /// "14:00 Danışman, 14:30 Lab.": reminders within 30 minutes, in the order of their times.
    case merged([Item])
    /// "Lab raporu bugün 23:59. Burs formu yarın.": at most two open deadlines, nearest first.
    case morning([Due])
    /// "Dişçiyi ara duruyor.": the one repeat after "Sonra" (made by the app, never planned here).
    case again(title: String)

    /// The key and its arguments as one plain string, for stable ids.
    var canonical: String {
        switch self {
        case .before(let t, let title, let m): return ["before", t.hhmm, title, String(m)].joined(separator: "\u{1F}")
        case .now(let title): return ["now", title].joined(separator: "\u{1F}")
        case .merged(let items): return (["merged"] + items.flatMap { [$0.time.hhmm, $0.title] }).joined(separator: "\u{1F}")
        case .morning(let dues): return (["morning"] + dues.flatMap { [$0.title, $0.tomorrow ? "1" : "0", $0.time?.hhmm ?? ""] }).joined(separator: "\u{1F}")
        case .again(let title): return ["again", title].joined(separator: "\u{1F}")
        }
    }
}

/// One local notification to schedule: when it fires, about which things, and what it says.
public struct PlannedReminder: Hashable, Sendable {
    public enum Kind: String, Hashable, Sendable {
        /// A thing at a clock time, its lead before ("19:00 Coffs, yarım saat sonra.").
        case before
        /// A thing at its hour ("Şimdi: Dişçiyi ara.").
        case atHour
        /// Two or more reminders within 30 minutes, as one.
        case merged
        /// The silent morning line for deadlines due today or tomorrow.
        case morning
    }

    /// Stable: `t-<thingID>-<day>-<hhmm>-<hash>` or `m-<day>-<hash>`; the same state gives the same id,
    /// and changed words give a new one (the hash is of the line).
    public var id: String
    public var kind: Kind
    /// The fire day and wall-clock time in Core's calendar.
    public var day: Day
    public var time: ClockTime
    /// The fire instant: the wall-clock day and time in the calendar passed to `plan` (the device's
    /// zone in the app, Istanbul when none is passed).
    public var fireDate: Date
    /// The things it is about, in the order the line names them.
    public var things: [ThingID]
    public var line: ReminderLine
    /// True only for one plain thing at its hour: the notification carries "Kapat" and "Sonra".
    public var closable: Bool

    /// The morning line is delivered silently (`.passive`); the others with the default sound (`.active`).
    public var passive: Bool { kind == .morning }
}

/// Which reminders his things call for now (decision log §74): a pure function from state to plan,
/// like `Offers`. The app schedules the difference after every save, on foreground, at day change
/// and on a time-zone change.
public enum ReminderPlan {
    /// Days ahead that are planned, today included.
    public static let horizonDays = 7
    /// At most this many pending requests (headroom under iOS's 64); the earliest are kept.
    public static let limit = 40
    /// At most this many reminders fire on one day; the earliest are kept.
    public static let perDay = 4
    /// Reminders this close (in minutes, inclusive) merge into one.
    public static let mergeMinutes = 30
    /// The morning line comes this long after the day's start.
    public static let morningAfterDayStart = 60

    /// The reminders to have pending at `now`, earliest first.
    public static func plan(_ state: OffloadState, now: Now, settings: ReminderSettings = .init(), day: DaySettings = .init(),
                            calendar: Calendar = .offload) -> [PlannedReminder] {
        plan(state, now: now, settings: settings, day: day, calendar: calendar, limit: limit)
    }

    /// A moment as minutes since 1970-01-01 00:00 on the wall clock.
    private typealias Minute = Int

    private struct Hit {
        var at: Minute
        var item: ReminderLine.Item
        var thing: Thing
        var lead: Int
    }

    static func plan(_ state: OffloadState, now: Now, settings: ReminderSettings = .init(), day: DaySettings = .init(),
                     calendar: Calendar = .offload, limit: Int) -> [PlannedReminder] {
        guard settings.enabled else { return [] }
        let start: Minute = now.day.ordinal * 1440 + now.time.minutes
        let end: Minute = now.day.adding(days: horizonDays).ordinal * 1440
        func inside(_ m: Minute) -> Bool { m > start && m < end }

        // 1. Things at a clock time: a fixed entry its lead before, a plain thing at its hour, unless he
        // chose otherwise for that thing. A weekly entry only when he asked for it.
        var hits: [Hit] = []
        for t in state.things where t.state == .open && t.work == nil {
            let lead = t.remindMinutes ?? (t.kind == .fixed ? settings.leadMinutes : 0)
            guard lead >= 0 else { continue }
            var times: [(Day, ClockTime)] = []
            switch t.when {
            case .time(let d, let clock): times = [(d, clock)]
            case .weekly(let w, let clock) where t.remindMinutes != nil:
                times = (0...horizonDays).map { now.day.adding(days: $0) }.filter { $0.weekday == w }.map { ($0, clock) }
            default: break
            }
            for (d, clock) in times {
                let at = d.ordinal * 1440 + clock.minutes - lead
                if inside(at) { hits.append(Hit(at: at, item: .init(time: clock, title: t.title), thing: t, lead: lead)) }
            }
        }
        hits.sort { ($0.at, $0.item.time, $0.thing.id) < ($1.at, $1.item.time, $1.thing.id) }

        // 2. Merge what fires within 30 minutes of the first of a run.
        var runs: [[Hit]] = []
        for h in hits {
            if let first = runs.last?.first, h.at - first.at <= mergeMinutes { runs[runs.count - 1].append(h) } else { runs.append([h]) }
        }
        var planned: [(at: Minute, kind: PlannedReminder.Kind, things: [ThingID], line: ReminderLine, closable: Bool)] = runs.map { run in
            if run.count == 1, let h = run.first {
                if h.lead > 0 { return (h.at, .before, [h.thing.id], .before(time: h.item.time, title: h.item.title, minutes: h.lead), false) }
                return (h.at, .atHour, [h.thing.id], .now(title: h.item.title), h.thing.kind == .thing)
            }
            // In the order of the things' own times (the fire time plus its lead).
            let ordered = run.sorted { ($0.at + $0.lead, $0.thing.id) < ($1.at + $1.lead, $1.thing.id) }
            return (run[0].at, .merged, ordered.map(\.thing.id), .merged(ordered.map(\.item)), false)
        }

        // 3. The morning line: open deadlines due that day or the next, not passed by then, at most two.
        let morning = min(1439, day.dayStart.minutes + morningAfterDayStart)
        let deadlines = Views.deadlines(state).filter { ($0.remindMinutes ?? 0) >= 0 }
        for k in 0..<horizonDays {
            let d = now.day.adding(days: k)
            let at = d.ordinal * 1440 + morning
            guard inside(at) else { continue }
            let dues = deadlines.filter { t in
                let dl = t.deadline!
                if dl.day == d { return dl.time.map { d.ordinal * 1440 + $0.minutes > at } ?? true }
                return dl.day == d.adding(days: 1)
            }.prefix(2)
            guard !dues.isEmpty else { continue }
            planned.append((at, .morning, dues.map(\.id),
                            .morning(dues.map { .init(title: $0.title, tomorrow: $0.deadline!.day != d, time: $0.deadline!.time) }), false))
        }

        // 4. At most four a day, earliest kept; then the hard limit, earliest kept.
        planned.sort { ($0.at, $0.things.first?.rawValue ?? "") < ($1.at, $1.things.first?.rawValue ?? "") }
        var perDayCount: [Int: Int] = [:]
        planned = planned.filter { p in
            perDayCount[p.at / 1440, default: 0] += 1
            return perDayCount[p.at / 1440]! <= perDay
        }
        return planned.prefix(max(0, limit)).compactMap { p in
            let d = Day(ordinal: p.at / 1440)
            let clock = ClockTime(hour: p.at % 1440 / 60, minute: p.at % 60)!
            guard let fire = calendar.date(d, clock) else { return nil }
            let hash = fnv1a(([p.kind.rawValue] + p.things.map(\.rawValue) + [p.line.canonical]).joined(separator: "\u{1E}"))
            let id = p.kind == .morning
                ? "m-\(d.iso)-\(hash)"
                : "t-\(p.things[0].rawValue)-\(d.iso)-\(clock.hhmm.replacingOccurrences(of: ":", with: ""))-\(hash)"
            return PlannedReminder(id: id, kind: p.kind, day: d, time: clock, fireDate: fire, things: p.things, line: p.line, closable: p.closable)
        }
    }

    /// FNV-1a, 32 bits, as eight hex digits: the same text gives the same id on every run and build.
    static func fnv1a(_ s: String) -> String {
        var h: UInt32 = 2_166_136_261
        for b in s.utf8 {
            h ^= UInt32(b)
            h = h &* 16_777_619
        }
        return String(format: "%08x", h)
    }
}
