import OffloadCore

/// What the home screen and a thing's pop say, derived from the core's state (pure, testable).
public enum Home {
    // MARK: Header (docs/research/header_voice.md, the slice's subset)

    /// "Pazar, 29 Kasım"
    public static func dateLine(_ now: Now) -> String {
        "\(Prompt.weekdays[now.day.weekday.index]), \(now.day.day) \(Prompt.months[now.day.month - 1])"
    }

    /// One sentence about one day: today, or tomorrow from 22:00. Rules in order: a deadline that
    /// day; two fixed entries overlapping; otherwise the weight of the day in time. No counts, no
    /// clock times, no questions.
    public static func headerLine(_ state: OffloadState, now: Now, settings: DaySettings = .init()) -> String {
        let night = now.time.hour >= 22
        let day = night ? now.day.adding(days: 1) : now.day
        let word = night ? "Yarın" : "Bugün"

        let due = Views.deadlines(state).filter { $0.deadline!.day == day && $0.kind == .thing }
        if let first = due.first {
            let part = first.deadline!.time.map { partWord(for: $0) }
            let title = first.title
            if title.count <= 18 {
                if let part { return "\(title) \(night ? "yarın" : "bu") \(part) teslim." }
                return "\(title) \(night ? "yarın" : "bugün") teslim."
            }
            if let part { return "\(night ? "Yarın" : "Bu") \(part) bir teslim var." }
            return "\(word) bir teslim var."
        }

        let s = DayView.summary(state, on: day, now: night ? Now(day: day, time: settings.dayStart) : now, settings: settings)
        if let overlap = firstOverlap(s.entries) {
            return "\(capitalized(partWord(for: overlap))) bir çakışma var."
        }
        let small = DayView.things(state, on: day).filter { $0.work == nil }.count
        if s.thingCount == 0 && s.entries.isEmpty { return "\(word) açık." }
        let load = s.shareHours + 0.25 * Double(small)
        if load > s.freeHours { return night ? "Yarına hepsi sığmıyor." : "Bugüne hepsi sığmıyor." }
        if s.weight == .full { return night ? "Yarın dolu, ama sığıyor." : "Dolu bir gün, ama sığıyor." }
        if load < s.freeHours * 0.4 { return "\(word) hafif." }
        return night ? "Hepsi yarına sığıyor." : "Hepsi bugüne sığıyor."
    }

    static func firstOverlap(_ entries: [DayEntry]) -> ClockTime? {
        let fixed = entries.filter { $0.kind == .fixed }
        for (i, a) in fixed.enumerated() {
            for b in fixed[(i + 1)...] where b.start.minutes < a.end { return b.start }
        }
        return nil
    }

    static func partWord(for t: ClockTime) -> String {
        switch t.hour {
        case ..<12: return "sabah"
        case 12..<14: return "öğlen"
        case 14..<17: return "öğleden sonra"
        case 17..<22: return "akşam"
        default: return "gece"
        }
    }

    static func capitalized(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }

    // MARK: Day line (the collapsed form: one plain sentence)

    public static func dayLine(_ state: OffloadState, now: Now, settings: DaySettings = .init()) -> String {
        let entries = DayView.entries(state, on: now.day, settings: settings).filter { $0.end > now.time.minutes }
        guard !entries.isEmpty else { return "Bugün saatli bir şey yok." }
        return entries.map { "\($0.start.hhmm) \($0.title)" }.joined(separator: ", ") + "."
    }

    // MARK: Lists

    public struct Sections: Hashable, Sendable {
        /// On you today: small things for today, today's shares, things due today, done-today things last.
        public var today: [Thing]
        /// Everything else still open, in capture order (nothing is hidden).
        public var later: [Thing]
    }

    public static func sections(_ state: OffloadState, now: Now) -> Sections {
        let onToday = DayView.things(state, on: now.day)
        let todayIDs = Set(onToday.map(\.id))
        let closedToday = state.things.filter { t in
            guard t.kind == .thing else { return false }
            if t.state != .open { return t.closedOn == now.day }
            return t.work?.share(on: now.day)?.status == .closed
        }
        let shown = todayIDs.union(closedToday.map(\.id))
        let later = state.things.filter { $0.state == .open && $0.kind == .thing && !shown.contains($0.id) }
        return Sections(today: onToday + closedToday, later: later)
    }

    /// The small grey detail under a row: area, then the time or the deadline as a plain fact.
    public static func detail(_ t: Thing, now: Now) -> String {
        var parts = [Copy.areaName(t.area)]
        if let w = t.work, let s = w.share(on: now.day), s.status == .open {
            parts.append("bugün " + amount(s.amount, w.unit))
        }
        switch t.when {
        case .time(let d, let time) where d == now.day: parts.append(time.hhmm)
        case .day(let d, let part?) where d == now.day: parts.append(partName(part))
        default: break
        }
        if let d = t.deadline { parts.append(deadlineText(d, now: now)) }
        if t.state == .done { parts.append("bitti") }
        if t.state == .dropped { parts.append("bıraktın") }
        return parts.joined(separator: " · ")
    }

    static func amount(_ a: Double, _ unit: WorkUnit) -> String {
        if unit == .steps { return a == 1 ? "bir adım" : "\(fmt(a)) adım" }
        return a == 0.5 ? "yarım saat" : "\(fmt(a)) saat"
    }

    static func fmt(_ x: Double) -> String {
        x.rounded() == x ? String(Int(x)) : String(Int(x)) + ",5"
    }

    static func partName(_ p: PartOfDay) -> String {
        switch p {
        case .morning: return "sabah"
        case .noon: return "öğlen"
        case .afternoon: return "öğleden sonra"
        case .evening: return "akşam"
        case .night: return "gece"
        }
    }

    /// A deadline as a plain fact, never as lateness.
    static func deadlineText(_ d: Deadline, now: Now) -> String {
        let when: String
        switch Views.deadlineFact(d, now: now) {
        case .daysLeft(0): when = "bugün teslim"
        case .daysLeft(1): when = "yarın teslim"
        case .daysLeft(let n): when = "\(Prompt.weekdays[d.day.weekday.index]) teslim, \(n) gün var"
        case .passed: return "teslim günü \(d.day.day) \(Prompt.months[d.day.month - 1])"
        }
        return d.time.map { "\(when) · \($0.hhmm)" } ?? when
    }

    // MARK: Pop (design A reduced: head, one sentence, choices)

    public struct Choice: Hashable, Sendable {
        public var label: String
        public var action: Action
    }

    /// The bot says the facts once, in one or two short clauses.
    public static func sentence(_ t: Thing, now: Now) -> String {
        var parts: [String] = []
        if let w = t.work {
            let left = w.remaining
            parts.append("Toplam \(amount(w.total, w.unit)), \(amount(left, w.unit)) kaldı")
        }
        if let d = t.deadline {
            parts.append(capitalized(deadlineText(d, now: now)))
        } else if t.work == nil {
            switch t.when {
            case .none: parts.append("Tarihi yok, ben tutuyorum")
            case .day(let d, let p): parts.append(dayName(d, now: now) + (p.map { ", " + partName($0) } ?? ""))
            case .time(let d, let time): parts.append(dayName(d, now: now) + " " + time.hhmm)
            case .weekly(let w, let time): parts.append("Her \(Prompt.weekdays[w.index].lowercased()) \(time.hhmm)")
            }
        }
        var s = parts.joined(separator: ". ") + "."
        if let note = t.note { s += " " + note.trimmingCharacters(in: .whitespaces) + (note.hasSuffix(".") ? "" : ".") }
        return s
    }

    static func dayName(_ d: Day, now: Now) -> String {
        switch now.day.days(until: d) {
        case 0: return "Bugün"
        case 1: return "Yarın"
        default: return "\(Prompt.weekdays[d.weekday.index]) \(d.day) \(Prompt.months[d.month - 1])"
        }
    }

    /// Bitti, Bugün değil (only when it is on today), Bırak. Fixed entries and closed things have none.
    public static func choices(_ t: Thing, now: Now) -> [Choice] {
        guard t.state == .open, t.kind == .thing else { return [] }
        var out: [Choice] = []
        let onToday: Bool
        if let w = t.work {
            let share = w.share(on: now.day)
            onToday = share?.status == .open
            if onToday { out.append(Choice(label: Copy.choiceDone, action: .close(t.id))) }
        } else {
            onToday = t.when.day == now.day
            out.append(Choice(label: Copy.choiceDone, action: .close(t.id)))
        }
        if onToday { out.append(Choice(label: Copy.choiceNotToday, action: .notToday(t.id))) }
        out.append(Choice(label: Copy.choiceDrop, action: .drop(t.id)))
        return out
    }
}
