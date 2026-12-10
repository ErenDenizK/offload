import Foundation
import OffloadCore

/// The picture the agent reads, laid out as he sees his screen: today's list (everything shown there,
/// each with why it is there), the coming days, the deadline strip, works, waiting things and what
/// closed today. One compact JSON line per item, sorted keys, so the same things give the same text.
public enum AgentView {
    public static let days = 14
    public static let maxThings = 60
    public static let maxWaiting = 15

    public static func render(_ state: OffloadState, now: Now, settings: DaySettings = .init()) -> [String] {
        let today = now.day
        let s = DayView.summary(state, on: today, now: now, settings: settings)
        var lines = ["TODAY \(today.iso) (\(s.weight.rawValue), \(round2(s.freeHours)) free hours left):"]
        lines += s.entries.map { e in
            var o: [String: JSONValue] = ["fixed": .string(e.title), "id": .string(e.id.rawValue), "start": .string(e.start.hhmm), "end": .string(clock(e.end))]
            if let r = state[e.id]?.remindMinutes { o["remind_minutes"] = .number(Double(r)) }
            return Prompt.encodeLine(.object(o))
        }
        let onToday = DayView.things(state, on: today, today: today)
        lines += onToday.prefix(maxThings).map { t in
            var o = Prompt.compact(t, today: today)
            if case .object(var d) = o { d["on_today"] = .string(reason(t, today: today)); o = .object(d) }
            return Prompt.encodeLine(o)
        }
        if s.entries.isEmpty && onToday.isEmpty { lines.append("(nothing)") }

        lines.append("COMING DAYS (days not listed hold nothing):")
        lines += self.days(state, now: now, from: today.adding(days: 1), through: today.adding(days: days - 1), settings: settings, skipEmpty: true,
                           limit: max(0, maxThings - onToday.count))

        func section(_ title: String, _ things: [Thing]) {
            guard !things.isEmpty else { return }
            lines.append(title)
            lines += things.map { Prompt.encodeLine(Prompt.compact($0, today: today)) }
        }
        section("DEADLINES (the strip, nearest first):", Views.deadlines(state))
        let works = state.things.filter { $0.state == .open && $0.work != nil }
        if !works.isEmpty {
            lines.append("WORKS (planned over days by the app):")
            lines += works.map { t in
                Prompt.encodeLine(.object(["id": .string(t.id.rawValue), "title": .string(t.title), "total": .number(t.work!.total),
                                           "done": .number(t.work!.done), "unplaced": .number(t.work!.unplaced(from: today))]))
            }
        }
        section("WAITING (no day, no deadline):", Array(Views.waiting(state).prefix(maxWaiting)))
        section("CLOSED TODAY:", state.things.filter { $0.state != .open && $0.closedOn == today })
        return lines
    }

    /// Why a thing is on today's list. `not_today` works for the first three; a thing that is there
    /// only through its deadline has no day of its own to move.
    /// A carried thing names its stored day twice over: shown on today is not the same as being today's
    /// (l02: a pull to today was answered "it is already on today" and its day stayed yesterday).
    static func reason(_ t: Thing, today: Day) -> String {
        if t.work?.share(on: today)?.status == .open { return "today's share of a work" }
        let still = { (d: Day) in "; its day is still \(d.iso) until it is moved" }
        if let p = t.pickedFor, t.work == nil, p <= today { return p == today ? "picked for today" : "picked for \(p.iso), carried to today" + still(p) }
        if let d = t.when.day, d <= today { return d == today ? "set for today" : "set for \(when(t.when)), which passed; carried to today" + still(d) }
        if let d = t.deadline { return d.day == today ? "deadline is today (no day of its own)" : "deadline passed on \(d.day.iso) (no day of its own)" }
        if !Order.hasPlace(t) { return "said in order with a thing on today (no day of its own)" }
        return "on today"
    }

    /// One JSON line per day from `from` through `through`: weight, free hours, fixed entries, things.
    public static func days(_ state: OffloadState, now: Now, from: Day, through: Day, settings: DaySettings = .init(),
                            skipEmpty: Bool = false, limit: Int = maxThings) -> [String] {
        var lines: [String] = []
        var left = limit
        var d = from
        while d <= through && from.days(until: d) < 62 {
            defer { d = d.adding(days: 1) }
            let s = DayView.summary(state, on: d, now: now, settings: settings)
            let things = DayView.things(state, on: d, today: now.day)
            if skipEmpty, s.entries.isEmpty, things.isEmpty { continue }
            var o: [String: JSONValue] = ["day": .string(d.iso), "weight": .string(s.weight.rawValue),
                                          "free_hours": .number(round2(s.freeHours)), "share_hours": .number(s.shareHours)]
            if !s.entries.isEmpty {
                o["fixed"] = .array(s.entries.map { e in
                    var f: [String: JSONValue] = ["id": .string(e.id.rawValue), "title": .string(e.title), "start": .string(e.start.hhmm), "end": .string(clock(e.end))]
                    if let r = state[e.id]?.remindMinutes { f["remind_minutes"] = .number(Double(r)) }
                    return .object(f)
                })
            }
            if !things.isEmpty, left > 0 {
                let take = things.prefix(left)
                o["things"] = .array(take.map { Prompt.compact($0, today: now.day) })
                left -= take.count
            }
            lines.append(Prompt.encodeLine(.object(o)))
        }
        return lines
    }

    /// One thing in full, for the `thing` tool.
    public static func detail(_ t: Thing, now: Now) -> String {
        var line = Prompt.compact(t, today: now.day)
        if case .object(var o) = line {
            o["sits"] = .string(sits(t, now: now))
            if let n = t.note { o["note"] = .string(n) }
            if let w = t.work {
                // Only today's and coming shares, and the plain totals: a passed day that was not done is
                // simply part of "left" (the planner spreads it), never a status that reads as a miss.
                if case .object(var wo)? = o["work"] {
                    wo["left"] = .number(w.remaining)
                    o["work"] = .object(wo)
                }
                o["shares"] = .array(w.shares.filter { $0.day >= now.day }.map { .object(["day": .string($0.day.iso), "amount": .number($0.amount),
                                                             "done": .number($0.done), "status": .string($0.status.rawValue)]) })
                if !w.stepNames.isEmpty { o["steps"] = .array(w.stepNames.map(JSONValue.string)) }
            }
            line = .object(o)
        }
        return Prompt.encodeLine(line)
    }

    /// Where a thing sits on his screen now, in a few words (a tool's result says this after every change).
    public static func sits(_ t: Thing, now: Now) -> String {
        switch t.state {
        case .done: return "closed"
        case .dropped: return "dropped"
        case .open: break
        }
        let due = t.deadline.map { ", due \($0.day.iso)" + ($0.time.map { " \($0.hhmm)" } ?? "") } ?? ""
        if t.kind == .fixed { return "fixed list, " + when(t.when, today: now.day) }
        if t.work != nil {
            return "a work planned by the app" + (t.pickedFor.map { ", from \(dayWord($0, today: now.day))" } ?? "") + due
        }
        if t.schedule != .none {
            return when(t.schedule, today: now.day) + (t.schedule.day.map { $0 < now.day } == true ? "; shows on today because that day passed" : "") + due
        }
        if let d = t.deadline {
            return "deadline strip" + due + (d.day <= now.day ? "; shows on today because the deadline \(d.day == now.day ? "is today" : "passed")" : "")
        }
        return "waiting (no day)"
    }

    static func dayWord(_ d: Day, today: Day) -> String {
        switch today.days(until: d) {
        case 0: return "today"
        case 1: return "tomorrow \(d.iso)"
        default: return d.iso
        }
    }

    static func when(_ w: When, today: Day? = nil) -> String {
        func day(_ d: Day) -> String { today.map { dayWord(d, today: $0) } ?? d.iso }
        switch w {
        case .none: return "no day"
        case .day(let d, let p): return day(d) + (p.map { " " + $0.rawValue } ?? "")
        case .time(let d, let t): return "\(day(d)) \(t.hhmm)"
        case .weekly(let w, let t): return "every \(w.rawValue) \(t.hhmm)"
        }
    }

    static func clock(_ minutes: Int) -> String {
        ClockTime(hour: min(23, minutes / 60), minute: minutes >= 1440 ? 59 : minutes % 60)!.hhmm
    }

    static func round2(_ x: Double) -> Double { (x * 100).rounded() / 100 }
}
