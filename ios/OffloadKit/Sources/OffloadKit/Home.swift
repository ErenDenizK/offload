import OffloadCore

/// What the home screen and a thing's pop say, as structured values derived from the core's state.
/// The app turns them into words through its String Catalog and Foundation formatters.
public enum Home {
    // MARK: Header (docs/research/header_voice.md, the slice's subset)

    /// One sentence about one day. No counts, no clock times, no questions.
    public enum Header: Hashable, Sendable {
        /// A deadline that day. `title` is nil when it is too long for one line.
        case deadline(title: String?, part: PartOfDay?)
        /// Two fixed entries overlap in this part of the day.
        case overlap(PartOfDay)
        case open
        case light
        case fits
        case full
        case tooMuch
    }

    public struct HeaderLine: Hashable, Sendable {
        public var header: Header
        /// From 22:00 to 04:00 the header talks about the coming day (`DayView.headerDay`).
        public var tomorrow: Bool
    }

    /// Rules in order: a deadline that day; two fixed entries overlapping; the weight of the day in time.
    public static func header(_ state: OffloadState, now: Now, settings: DaySettings = .init()) -> HeaderLine {
        let (day, night) = DayView.headerDay(now, settings: settings)
        func line(_ h: Header) -> HeaderLine { HeaderLine(header: h, tomorrow: night) }

        let due = Views.deadlines(state).filter { $0.deadline!.day == day && $0.kind == .thing }
        if let first = due.first {
            return line(.deadline(title: first.title.count <= 18 ? first.title : nil, part: first.deadline!.time.map(part(of:))))
        }
        let viewNow = night ? Now(day: day, time: settings.dayStart) : now
        let s = DayView.summary(state, on: day, now: viewNow, settings: settings)
        if let overlap = firstOverlap(s.entries) { return line(.overlap(part(of: overlap))) }
        if s.thingCount == 0 && s.entries.isEmpty { return line(.open) }
        let small = DayView.things(state, on: day, today: viewNow.day).filter { $0.work == nil }.count
        let load = s.shareHours + 0.25 * Double(small)
        // A work on that day whose shares cannot hold what is left before its deadline also does not fit.
        let short = DayView.things(state, on: day, today: viewNow.day).contains { t in
            guard let w = t.work else { return false }
            let planned = w.shares.filter { $0.status == .open && $0.day >= day }.reduce(0) { $0 + $1.amount }
            return planned + w.done < w.total
        }
        if load > s.freeHours || short { return line(.tooMuch) }
        if s.weight == .full { return line(.full) }
        if load < s.freeHours * 0.4 { return line(.light) }
        return line(.fits)
    }

    static func firstOverlap(_ entries: [DayEntry]) -> ClockTime? {
        let fixed = entries.filter { $0.kind == .fixed }
        for (i, a) in fixed.enumerated() {
            for b in fixed[(i + 1)...] where b.start.minutes < a.end { return b.start }
        }
        return nil
    }

    static func part(of t: ClockTime) -> PartOfDay {
        switch t.hour {
        case ..<12: return .morning
        case 12..<14: return .noon
        case 14..<17: return .afternoon
        case 17..<22: return .evening
        default: return .night
        }
    }

    // MARK: Day line (collapsed form: one plain sentence of the timed entries still ahead today)

    public static func dayLine(_ state: OffloadState, now: Now, settings: DaySettings = .init()) -> [DayEntry] {
        DayView.entries(state, on: now.day, settings: settings).filter { $0.end > now.time.minutes }
    }

    // MARK: Lists

    public struct Sections: Hashable, Sendable {
        /// On you today, then what was closed today (done things never vanish).
        public var today: [Thing]
        /// Everything else still open, in capture order (nothing is hidden).
        public var later: [Thing]
    }

    public static func sections(_ state: OffloadState, now: Now) -> Sections {
        let onToday = DayView.things(state, on: now.day, today: now.day)
        let todayIDs = Set(onToday.map(\.id))
        let closedToday = state.things.filter { t in
            guard t.kind == .thing, !todayIDs.contains(t.id) else { return false }
            return t.state != .open && t.closedOn == now.day
        }
        let shown = todayIDs.union(closedToday.map(\.id))
        let later = state.things.filter { $0.state == .open && $0.kind == .thing && !shown.contains($0.id) }
        return Sections(today: onToday + closedToday, later: later)
    }

    /// The parts of a row's detail line, in order; the app joins them with " · ".
    public enum Detail: Hashable, Sendable {
        case area(Area)
        case shareToday(Double, WorkUnit)
        case shareDone
        case time(ClockTime)
        case part(PartOfDay)
        case deadline(Deadline, DeadlineFact)
        case done
        case dropped
    }

    public static func detail(_ t: Thing, now: Now) -> [Detail] {
        var out: [Detail] = [.area(t.area)]
        if let w = t.work, let s = w.share(on: now.day) {
            out.append(s.status == .open ? .shareToday(s.amount, w.unit) : .shareDone)
        }
        switch t.when {
        case .time(let d, let time) where d == now.day: out.append(.time(time))
        case .day(let d, let p?) where d == now.day: out.append(.part(p))
        default: break
        }
        if let d = t.deadline { out.append(.deadline(d, Views.deadlineFact(d, now: now))) }
        if t.state == .done { out.append(.done) }
        if t.state == .dropped { out.append(.dropped) }
        return out
    }

    // MARK: Pop (design A reduced: head, one sentence of facts, choices)

    public enum Fact: Hashable, Sendable {
        case work(total: Double, remaining: Double, unit: WorkUnit)
        case deadline(Deadline, DeadlineFact)
        /// No day and no deadline: "Tarihi yok, ben tutuyorum."
        case undated
        /// `offset` is days from today (0 today, 1 tomorrow).
        case on(Day, offset: Int, part: PartOfDay?)
        case at(Day, offset: Int, ClockTime)
        case weekly(Weekday, ClockTime)
        case note(String)
    }

    /// The facts the bot says once, in order.
    public static func facts(_ t: Thing, now: Now) -> [Fact] {
        var out: [Fact] = []
        if let w = t.work { out.append(.work(total: w.total, remaining: w.remaining, unit: w.unit)) }
        if let d = t.deadline {
            out.append(.deadline(d, Views.deadlineFact(d, now: now)))
        } else if t.work == nil {
            switch t.schedule {
            case .none: out.append(.undated)
            case .day(let d, let p): out.append(.on(d, offset: now.day.days(until: d), part: p))
            case .time(let d, let time): out.append(.at(d, offset: now.day.days(until: d), time))
            case .weekly(let w, let time): out.append(.weekly(w, time))
            }
        }
        if let note = t.note { out.append(.note(note)) }
        return out
    }

    public enum ChoiceKind: Hashable, Sendable { case done, notToday, drop }

    public struct Choice: Hashable, Sendable {
        public var kind: ChoiceKind
        public var action: Action
    }

    /// Bitti, Bugün değil (only when it is on today), Bırak. Fixed entries and closed things have none.
    public static func choices(_ t: Thing, now: Now) -> [Choice] {
        guard t.state == .open, t.kind == .thing else { return [] }
        var out: [Choice] = []
        let onToday: Bool
        if let w = t.work {
            onToday = w.share(on: now.day)?.status == .open
            if onToday { out.append(Choice(kind: .done, action: .close(t.id))) }
        } else {
            onToday = t.when.day == now.day || t.pickedFor.map { $0 <= now.day } == true
            out.append(Choice(kind: .done, action: .close(t.id)))
        }
        if onToday { out.append(Choice(kind: .notToday, action: .notToday(t.id))) }
        out.append(Choice(kind: .drop, action: .drop(t.id)))
        return out
    }
}
