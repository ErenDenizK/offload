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
        return line(weight(state, on: day, now: viewNow, settings: settings))
    }

    /// The weight of a day in time, the header's last rule: open, too much, full, light or fits.
    static func weight(_ state: OffloadState, on day: Day, now: Now, settings: DaySettings = .init()) -> Header {
        let s = DayView.summary(state, on: day, now: now, settings: settings)
        if s.thingCount == 0 && s.entries.isEmpty { return .open }
        let small = DayView.things(state, on: day, today: now.day).filter { $0.work == nil }.count
        let load = s.shareHours + 0.25 * Double(small)
        // A work on that day whose shares cannot hold what is left before its deadline also does not fit.
        let short = DayView.things(state, on: day, today: now.day).contains { t in
            guard let w = t.work else { return false }
            let planned = w.shares.filter { $0.status == .open && $0.day >= day }.reduce(0) { $0 + $1.amount }
            return planned + w.done < w.total
        }
        if load > s.freeHours || short { return .tooMuch }
        if s.weight == .full { return .full }
        if load < s.freeHours * 0.4 { return .light }
        return .fits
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
        /// An open thing whose time or part of day passed on an earlier day (it sits in today's list, decision log
        /// §69): when that was, as a plain fact ("dün 15:00", "dün akşam"); `offset` is negative.
        case passed(Day, offset: Int, time: ClockTime?, part: PartOfDay?)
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
        default: if t.state == .open, let p = passedWhen(t, now: now) { out.append(p) }
        }
        if let d = t.deadline { out.append(.deadline(d, Views.deadlineFact(d, now: now))) }
        if t.state == .done { out.append(.done) }
        if t.state == .dropped { out.append(.dropped) }
        return out
    }

    /// A time or part of day on an earlier day, as `.passed` (nil for anything else, a bare day included).
    static func passedWhen(_ t: Thing, now: Now) -> Detail? {
        switch t.when {
        case .time(let d, let time) where d < now.day: return .passed(d, offset: now.day.days(until: d), time: time, part: nil)
        case .day(let d, let p?) where d < now.day: return .passed(d, offset: now.day.days(until: d), time: nil, part: p)
        default: return nil
        }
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

    // MARK: Pop menu (the prototype's menuFor, with every choice an operation the core already has)

    /// What a choice says. The app labels each through its String Catalog; the Turkish is the prototype's.
    public enum ChoiceKind: Hashable, Sendable {
        /// "Bitti": close the thing, or today's share of a work.
        case done
        /// "Bugün değil": straight off today, or a sub-menu of days.
        case notToday
        /// "Bugüne al".
        case toToday
        /// "Bugüne pay koy": a work with no share today gets one.
        case shareToday
        /// "Yeni tarih" (a passed deadline): a sub-menu of days.
        case newDate
        /// "Tarihsiz kalsın": the passed deadline is cleared.
        case undated
        /// "Bırak" (a thing, or the whole work under "Bütün iş…").
        case drop
        /// "Daha az yaptım…": a sub-menu of amounts below today's share.
        case less
        /// "Biraz daha yaptım…": a sub-menu of amounts after today's share closed.
        case more
        /// "Bütün iş…": Hepsi bitti · Bırak.
        case whole
        /// "Hepsi bitti".
        case allDone
        /// "Geri aç".
        case restore
        /// "Yarına" (under "Bugün değil").
        case tomorrow
        /// "Bir gün seç": a sub-menu of days.
        case pickDay
        /// "Sonra": back to waiting, undated.
        case later
        /// A day in a day list: offset 1 reads "Yarın", others the weekday ("Pazartesi").
        case day(Day, offset: Int)
        /// An amount in the work's unit: "Yarım saat", "1 saat", "2 adım".
        case amount(Double, WorkUnit)
    }

    /// One part of the menu. A leaf applies `action` through `Session.choose`; a part with `next` opens a sub-menu
    /// under a title row that names this part ("Bugün değil", then "Bir gün seç"); tapping the title row goes back.
    public struct Choice: Hashable, Sendable {
        public var kind: ChoiceKind
        /// The core operation; nil when the part opens `next`.
        public var action: Action?
        public var next: [Choice]

        public init(kind: ChoiceKind, action: Action) {
            self.kind = kind
            self.action = action
            next = []
        }

        public init(kind: ChoiceKind, next: [Choice]) {
            self.kind = kind
            action = nil
            self.next = next
        }
    }

    /// How many days "Bir gün seç" lists: the days after tomorrow ("Yarına" is its own part).
    public static let pickDays = 4
    /// The amounts "Daha az / Biraz daha yaptım" offer: the unit's granule doubled, three rungs (½, 1, 2 hours; 1, 2, 4 steps).
    static func rungs(_ unit: WorkUnit) -> [Double] { [1, 2, 4].map { $0 * unit.granule } }

    /// The menu of a thing's pop, by its state (lead ruling 7: only operations the core allows for that state):
    /// - closed: Geri aç;
    /// - a small thing whose deadline passed (no day of its own): Bitti · Yeni tarih… · Tarihsiz kalsın · Bırak;
    /// - on today by its day or time: Bitti · Bugün değil… · Bırak;
    /// - on today by its deadline alone: Bitti · Bırak (no operation takes a deadline day off today);
    /// - not on today (waiting, a later day, a deadline ahead): Bitti · Bugüne al · Bırak;
    /// - today's share of a work: Bitti · Daha az yaptım… · Bugün değil(…) · Bütün iş…;
    /// - today's share closed: Hepsi bitti · Biraz daha yaptım… · Geri aç; skipped: Geri aç;
    /// - a work with no share today: Bugüne pay koy · Bütün iş….
    /// Fixed entries have none: they pass.
    public static func choices(_ t: Thing, now: Now) -> [Choice] {
        guard t.kind == .thing else { return [] }
        let id = t.id, today = now.day
        guard t.state == .open else { return [Choice(kind: .restore, action: .restore(id))] }
        let drop = Choice(kind: .drop, action: .drop(id))
        if let w = t.work {
            let whole = Choice(kind: .whole, next: [Choice(kind: .allDone, action: .closeWork(id)), drop])
            guard let s = w.share(on: today) else {
                return [Choice(kind: .shareToday, action: .move(id, .day(today, part: nil))), whole]
            }
            switch s.status {
            case .open:
                var out = [Choice(kind: .done, action: .close(id))]
                let less = rungs(w.unit).filter { $0 < s.amount }
                if !less.isEmpty {
                    out.append(Choice(kind: .less, next: less.map { Choice(kind: .amount($0, w.unit), action: .closePart(id, amount: $0)) }))
                }
                // With days ahead before the deadline the planner places today's share; otherwise he picks the day.
                if let d = t.deadline, d.day > today {
                    out.append(Choice(kind: .notToday, action: .notToday(id)))
                } else {
                    out.append(Choice(kind: .notToday, next: notToday(t, now: now)))
                }
                return out + [whole]
            case .closed:
                let more = rungs(w.unit).filter { $0 <= w.remaining }
                return [Choice(kind: .allDone, action: .closeWork(id))]
                    + (more.isEmpty ? [] : [Choice(kind: .more, next: more.map { Choice(kind: .amount($0, w.unit), action: .closePart(id, amount: $0)) })])
                    + [Choice(kind: .restore, action: .restore(id))]
            case .skipped:
                return [Choice(kind: .restore, action: .restore(id))]
            }
        }
        let done = Choice(kind: .done, action: .close(id))
        if passed(t, now: now) {
            return [done, Choice(kind: .newDate, next: newDates(today).map { d in
                Choice(kind: .day(d, offset: today.days(until: d)), action: .edit(id, ThingPatch(deadline: .set(Deadline(day: d)))))
            }), Choice(kind: .undated, action: .edit(id, ThingPatch(deadline: .clear))), drop]
        }
        if plannedToday(t, today: today) { return [done, Choice(kind: .notToday, next: notToday(t, now: now)), drop] }
        if t.deadline.map({ $0.day <= today }) == true { return [done, drop] }
        return [done, Choice(kind: .toToday, action: .move(id, t.when.on(today))), drop]
    }

    /// "Bugün değil…": Yarına · Bir gün seç (the `pickDays` days after tomorrow) · Sonra (only without a deadline).
    static func notToday(_ t: Thing, now: Now) -> [Choice] {
        let days = (2..<(2 + pickDays)).map { now.day.adding(days: $0) }
        var out = [Choice(kind: .tomorrow, action: .notToday(t.id)),
                   Choice(kind: .pickDay, next: days.map { Choice(kind: .day($0, offset: now.day.days(until: $0)), action: .move(t.id, t.when.on($0))) })]
        if t.deadline == nil { out.append(Choice(kind: .later, action: .move(t.id, .none))) }
        return out
    }

    /// "Yeni tarih…": tomorrow, the coming Monday and the Friday of that week (the prototype's Yarın · Pazartesi · Cuma).
    static func newDates(_ today: Day) -> [Day] {
        let monday = today.adding(days: 7 - today.weekday.index)
        let days = [today.adding(days: 1), monday, monday.adding(days: Weekday.fri.index)]
        return days.enumerated().filter { i, d in !days[..<i].contains(d) }.map(\.element)
    }

    /// A small thing with no day of its own whose deadline has passed: a fact, never "overdue" (lead ruling 2).
    static func passed(_ t: Thing, now: Now) -> Bool {
        guard t.work == nil, t.schedule == .none, let d = t.deadline, case .passed = Views.deadlineFact(d, now: now) else { return false }
        return true
    }

    /// On today by its own day or time (what the core's "bugün değil" moves on).
    static func plannedToday(_ t: Thing, today: Day) -> Bool {
        t.pickedFor.map { $0 <= today } == true || t.when.day.map { $0 <= today } == true
    }

    // MARK: Pop sentence (design A: the facts once, then one request the UI draws strong)

    public struct SentencePart: Hashable, Sendable {
        public enum Role: Hashable, Sendable {
            /// Said once, dim (fg-2).
            case fact
            /// The one request, on its own line, strong (fg, 620).
            case request
        }

        public var role: Role
        public var say: Say

        public init(_ role: Role, _ say: Say) {
            self.role = role
            self.say = say
        }
    }

    /// What one part says. The app turns each into words through its String Catalog; the Turkish is the prototype's.
    public enum Say: Hashable, Sendable {
        // facts
        /// What it is: the thing's note.
        case note(String)
        /// "Tarihi yok, ben tutuyorum." (`pop.undated`).
        case undated
        /// "Yarın için tutuyorum." / "Pazartesi için tutuyorum." (offset 1 reads "Yarın").
        case holding(Day, offset: Int)
        /// "Teslim saati 23:59." (the leaf already shows the day).
        case lastHour(ClockTime)
        /// "Teslim tarihi geçti." A fact, never lateness.
        case deadlinePassed
        /// "Şimdi ile 17:00 arası boş." (an hours share, nothing on now, the next entry today at that time).
        case freeUntil(ClockTime)
        /// "Bugün bunun payı yok."
        case noShareToday
        /// "Sırada yarın 4 saat." (offset 1 reads "yarın").
        case nextShare(Day, offset: Int, amount: Double, unit: WorkUnit)
        /// "Bugünkü kısım kapandı."
        case shareClosed
        /// "Bitti." Not shown in the pop (the head row says it); kept for other callers.
        case closed
        /// "Bıraktın." Not shown in the pop; kept for other callers.
        case dropped
        /// When a time or part of day that passed on an earlier day was: "Dün 15:00." (`Detail.passed`).
        case passed(Day, offset: Int, time: ClockTime?, part: PartOfDay?)
        // requests
        /// "Yaptıysan kapatayım."
        case closeIfDone
        /// "Bitince kapatayım."
        case closeWhenDone
        /// "İstersen bugüne alayım."
        case bringToday
        /// "Bugün hafif; istersen öne alayım." (only when today weighs light or open, the header's weight rule).
        case bringForward
        /// "Yeni bir tarih vereyim mi?"
        case newDate
        /// "İstersen geri açayım."
        case reopen
        /// "Hepsi bittiyse kapatayım."
        case allDone
        /// "İstersen bugüne pay koyarım."
        case shareToday
    }

    /// The pop's sentence by rule (no model call): what it is and when, each said once and only when the row, the leaf
    /// or the band does not already show it, then the one request that matches the menu.
    public static func sentence(_ t: Thing, in state: OffloadState, now: Now, settings: DaySettings = .init()) -> [SentencePart] {
        guard t.kind == .thing else { return [] }
        func say(_ facts: [Say], _ request: Say) -> [SentencePart] {
            facts.map { SentencePart(.fact, $0) } + [SentencePart(.request, request)]
        }
        let today = now.day, note = t.note.map { [Say.note($0)] } ?? []
        switch t.state {
        case .done: return say([], .reopen)   // the head row already says it is done
        case .dropped: return say([], .reopen)
        case .open: break
        }
        if let w = t.work {
            guard let s = w.share(on: today), s.status != .skipped else {
                let next = w.shares.first { $0.status == .open && $0.day > today }
                let facts = [Say.noShareToday] + (next.map { [.nextShare($0.day, offset: today.days(until: $0.day), amount: $0.amount, unit: w.unit)] } ?? [])
                return say(facts, w.share(on: today) == nil ? .shareToday : .reopen)
            }
            if s.status == .closed { return say([.shareClosed], .allDone) }
            let free = w.unit == .hours ? freeUntil(state, now: now, settings: settings).map { [Say.freeUntil($0)] } ?? [] : []
            return say(note + free, .closeWhenDone)
        }
        if passed(t, now: now) { return say(note + [.deadlinePassed], .newDate) }
        if plannedToday(t, today: today) || t.deadline.map({ $0.day <= today }) == true {
            if case .passed(let d, let o, let time, let part)? = passedWhen(t, now: now) {
                return say(note + [.passed(d, offset: o, time: time, part: part)], .closeIfDone)
            }
            return say(note, .closeIfDone)
        }
        if let d = t.schedule.day, d > today { return say(note + [.holding(d, offset: today.days(until: d))], .bringToday) }
        if let d = t.deadline { return say(note + (d.time.map { [.lastHour($0)] } ?? []), .bringToday) }
        let light = [.light, .open].contains(weight(state, on: today, now: now, settings: settings))
        return say(note + [.undated], light ? .bringForward : .bringToday)
    }

    /// The start of today's next timed entry when nothing is on now.
    static func freeUntil(_ state: OffloadState, now: Now, settings: DaySettings) -> ClockTime? {
        let entries = DayView.entries(state, on: now.day, settings: settings)
        let m = now.time.minutes
        guard !entries.contains(where: { $0.start.minutes <= m && m < $0.end }) else { return nil }
        return entries.first { $0.start.minutes > m }?.start
    }
}

extension When {
    /// The same kind of plan on another day: a time keeps its time, a part of day its part; else a bare day.
    func on(_ d: Day) -> When {
        switch self {
        case .time(_, let t): return .time(d, t)
        case .day(_, let p): return .day(d, part: p)
        case .none, .weekly: return .day(d, part: nil)
        }
    }
}
