/// One timed entry on a day (a class, an appointment, a time the user chose). Fixed entries pass;
/// they are never ticked.
public struct DayEntry: Hashable, Sendable {
    public var id: ThingID
    public var title: String
    public var start: ClockTime
    /// End in minutes since midnight (may be 1440).
    public var end: Int
    public var kind: Kind
}

/// A free stretch, in minutes since midnight.
public struct Gap: Hashable, Sendable {
    public var from: Int
    public var to: Int
    public var minutes: Int { to - from }
}

public enum DayWeight: String, Hashable, Sendable {
    case light, full
}

/// What the header and the day line need for one day.
public struct DaySummary: Hashable, Sendable {
    public var day: Day
    public var weight: DayWeight
    /// Open things on you that day (small things, today's shares, things due that day). Fixed entries are not things.
    public var thingCount: Int
    /// Hours of the day's work shares (hour works only).
    public var shareHours: Double
    /// Hours held by timed entries.
    public var entryHours: Double
    /// Free hours left in the day window (for today: from now).
    public var freeHours: Double
    /// Timed entries in clock order.
    public var entries: [DayEntry]
    public var gaps: [Gap]
}

public enum DayView {
    /// The day the header speaks about. From `nightStart` (22:00) to `nightEnd` (04:00) it is the coming
    /// day, and `isTomorrow` is true: after 22:00 that is the next calendar day; after midnight it is
    /// the calendar day just begun, which he still thinks of as tomorrow.
    public static func headerDay(_ now: Now, settings: DaySettings = .init()) -> (day: Day, isTomorrow: Bool) {
        let m = now.time.minutes
        if m >= settings.nightStart.minutes { return (now.day.adding(days: 1), true) }
        if m < settings.nightEnd.minutes { return (now.day, true) }
        return (now.day, false)
    }

    public static func entries(_ state: OffloadState, on day: Day, settings: DaySettings = .init()) -> [DayEntry] {
        state.things.compactMap { t -> DayEntry? in
            guard t.state != .dropped, let start = t.when.start(on: day) else { return nil }
            let end = min(1440, start.minutes + (t.minutes ?? settings.defaultEntryMinutes))
            return DayEntry(id: t.id, title: t.title, start: start, end: end, kind: t.kind)
        }.sorted { ($0.start, $0.title) < ($1.start, $1.title) }
    }

    /// Free stretches in [from, to) not covered by any entry; stretches shorter than the minimum are left out.
    public static func gaps(_ entries: [DayEntry], from: Int, to: Int, minMinutes: Int) -> [Gap] {
        var gaps: [Gap] = []
        var cursor = from
        for e in entries.sorted(by: { $0.start < $1.start }) {
            if e.start.minutes > cursor { gaps.append(Gap(from: cursor, to: min(e.start.minutes, to))) }
            cursor = max(cursor, e.end)
            if cursor >= to { break }
        }
        if cursor < to { gaps.append(Gap(from: cursor, to: to)) }
        return gaps.filter { $0.minutes >= minMinutes }
    }

    /// The window of a day that can hold work: the settings' day, from now on today, and until a deadline's time.
    static func window(_ day: Day, now: Now, settings: DaySettings, until deadline: Deadline? = nil) -> (Int, Int) {
        var from = settings.dayStart.minutes, to = settings.dayEnd.minutes
        if day == now.day { from = max(from, now.time.minutes) }
        if let deadline, deadline.day == day, let t = deadline.time { to = min(to, t.minutes) }
        return (from, max(from, to))
    }

    public static func freeHours(_ state: OffloadState, on day: Day, now: Now, settings: DaySettings = .init(), until deadline: Deadline? = nil) -> Double {
        let (from, to) = window(day, now: now, settings: settings, until: deadline)
        return Double(gaps(entries(state, on: day, settings: settings), from: from, to: to, minMinutes: 0).reduce(0) { $0 + $1.minutes }) / 60
    }

    /// Open things that are on you on `day`: a work's open share that day, a thing picked for that day,
    /// a deadline that day. On `today`, a picked day, a time, a part of day or a deadline that passed on an earlier
    /// day rolls in as a fact, never as overdue (the thing's `when` still says the time that passed).
    /// A thing with no place of its own that was said in order with one of these comes with it (`Order.carrier`).
    public static func things(_ state: OffloadState, on day: Day, today: Day) -> [Thing] {
        let on = { (d: Day?) in d.map { day == today ? $0 <= day : $0 == day } ?? false }
        func own(_ t: Thing) -> Bool {
            if t.work?.share(on: day)?.status == .open || on(t.deadline?.day) { return true }
            return t.work == nil && (on(t.pickedFor) || on(t.when.day))
        }
        let ordered = state.things.contains { $0.after != nil }
        return state.things.filter { t in
            guard t.state == .open, t.kind == .thing else { return false }
            return own(t) || ordered && Order.carrier(of: t, in: state).map(own) == true
        }
    }

    public static func summary(_ state: OffloadState, on day: Day, now: Now, settings: DaySettings = .init()) -> DaySummary {
        let entries = entries(state, on: day, settings: settings)
        let (from, to) = window(day, now: now, settings: settings)
        let gaps = gaps(entries, from: from, to: to, minMinutes: settings.minGapMinutes)
        let onYou = things(state, on: day, today: now.day)
        let shareHours = onYou.compactMap { t in t.work.flatMap { $0.unit == .hours ? $0.share(on: day)?.amount : nil } }.reduce(0, +)
        let entryHours = Double(entries.reduce(0) { $0 + ($1.end - $1.start.minutes) }) / 60
        let free = freeHours(state, on: day, now: now, settings: settings)
        let full = onYou.count > settings.fullDayThings || shareHours > free
        return DaySummary(day: day, weight: full ? .full : .light, thingCount: onYou.count, shareHours: shareHours,
                          entryHours: entryHours, freeHours: free, entries: entries, gaps: gaps)
    }
}
