import Foundation
import OffloadCore
import OffloadKit

extension Tokens.AreaKey {
    /// The core's area → the design's area key (shape and colour).
    init(_ a: Area) {
        switch a {
        case .school: self = .okul
        case .official: self = .resmi
        case .home: self = .ev
        case .work: self = .is
        case .myself: self = .kendim
        case .social: self = .sosyal
        }
    }
}

/// One deadline card in the strip.
struct StripItem: Identifiable, Sendable {
    let id: String
    let area: Tokens.AreaKey
    let title: String
    let day: Day
    /// "23:59" on the day itself, else "n gün".
    let due: String
    let weekday: String
    let dayNumber: String
    /// The deadline's own time ("23:59"), for the overview's rows.
    var hour: String = ""
}

/// A work with today's share, pinned at the top of today (closed form).
struct PinnedWork: Sendable {
    let id: String
    let area: Tokens.AreaKey
    let title: String
    let due: String
    let leaf: (weekday: String, day: String)?
    /// Day segments by hours: done before today, today, later.
    let segments: [(kind: Kind, amount: Double)]
    let share: RowModel
    /// Done so far, and the due line ("Cuma 17:00 teslim").
    var doneAmount: Double = 0
    var unit: WorkUnit = .hours
    var dueLine: String = ""
    /// The open form's columns (earlier days folded into one).
    var columns: [Column] = []
    struct Column: Sendable { let kind: Kind; let amount: Double; let label: String }
    enum Kind: Sendable { case done, today, later }
}

/// What the home shows, composed from the core's views (OffloadCore `Views`, `DayView`; OffloadKit `Home`).
/// Display only: every decision about the things is the core's.
struct HomeData: Sendable {
    let date: String
    let sentence: String
    let sub: String
    let dayEntries: [DayEntry]
    let deadlines: [StripItem]
    let barDays: [Day]
    let pinned: PinnedWork?
    let today: [RowModel]
    /// Today's stacks (groups), the undated things kept in today, the waiting stack, and later days as stacks.
    let groups: [GroupModel]
    let picks: [RowModel]
    let waiting: GroupModel?
    let ahead: [GroupModel]
    /// "Dün n şey kapandı": what was closed yesterday (the core's history), nil when nothing.
    let closedYesterday: String?
    let now: Now
    /// Today holds no row, stack or work (its label is not drawn).
    var todayEmpty: Bool { pinned == nil && today.isEmpty && groups.isEmpty && picks.isEmpty && waiting == nil }

    /// Display samples the core does not hold (the Gallery's, from the prototype): the header words and the
    /// "since" words of waiting things.
    struct Display: Sendable { var sentence: String?; var sub: String?; var since: [String: String] = [:] }

    init(_ state: OffloadState, now: Now, display: Display = Display(sentence: nil, sub: nil), relations: Bool = false) {
        self.now = now
        date = Words.dateLine(now)
        sentence = display.sentence ?? Words.header(Home.header(state, now: now))
        sub = display.sub ?? Words.dayLine(Home.dayLine(state, now: now), on: now.day)
        dayEntries = Home.dayLine(state, now: now)

        let upcoming = Views.deadlines(state).filter {
            if case .daysLeft = Views.deadlineFact($0.deadline!, now: now) { return true } else { return false }
        }
        deadlines = upcoming.map { t in
            let d = t.deadline!
            return StripItem(id: t.id.rawValue, area: Tokens.AreaKey(t.area), title: t.title, day: d.day,
                             due: HomeData.dueWord(d, now: now) ?? "", weekday: Words.weekdayShort(d.day), dayNumber: Words.dayNumber(d.day),
                             hour: (d.time ?? ClockTime(hour: 23, minute: 59)!).hhmm)
        }
        let lastDue = upcoming.map(\.deadline!.day).max() ?? now.day
        let span = max(Tokens.Motion.Strip.barDays, now.day.days(until: lastDue) + 1)
        barDays = (0..<span).map { now.day.adding(days: $0) }

        // The pinned work: the core's work with an open share today and a deadline later.
        let todays = DayView.things(state, on: now.day, today: now.day)
        let work = todays.first { t in t.work != nil && t.deadline.map { $0.day > now.day } == true }
        pinned = work.map { HomeData.pinned($0, now: now) }

        // Today's rows in the things' own order: today's things (works not pinned show their share), a passed
        // deadline as a fact (lead ruling 2), and what was closed today stays where it was, in its done form.
        var rows: [(Thing, RowModel)] = []
        for t in state.things where t.id != work?.id && t.group == nil && t.kind != .fixed {
            let isToday = todays.contains { $0.id == t.id }
            let passed = t.work == nil && t.state == .open && t.deadline.map { if case .passed = Views.deadlineFact($0, now: now) { true } else { false } } == true
            let closedToday = t.state != .open && t.closedOn == now.day
            if let w = t.work, isToday, let s = w.shares.first(where: { $0.day == now.day }) {
                let step = w.stepNames.indices.contains(Int(w.done)) ? w.stepNames[Int(w.done)] : t.title
                rows.append((t, RowModel(id: "share:" + t.id.rawValue, area: Tokens.AreaKey(t.area), title: step,
                                     facts: [t.title, String(localized: "detail.shareToday \(Words.amount(s.amount - s.done, w.unit))")].joined(separator: " · "),
                                     form: .open, hour: t.deadline?.time.map { Words.time($0, on: now.day) },
                                     leaf: t.deadline.map { (Words.weekdayShort($0.day), Words.dayNumber($0.day)) })))
            } else if t.work == nil && t.pickedFor == nil && (isToday || passed || closedToday) {
                rows.append((t, HomeData.row(t, now: now)))
            }
        }

        let byID = Dictionary(state.things.map { ($0.id.rawValue, $0) }, uniquingKeysWith: { a, _ in a })
        groups = Views.groups(state).compactMap { g in
            let found = g.ids.compactMap { byID[$0.rawValue] }.filter { t in todays.contains { $0.id == t.id } }
            guard found.count > 1 else { return nil }   // ruling 7: a stack of one is a row
            let (ts, joins) = HomeData.stack(found, in: state, relations: relations)
            return GroupModel(id: "g:" + g.name, name: g.name, areas: ts.map { Tokens.AreaKey($0.area) }, count: ts.count,
                              items: ts.map { (id: $0.id.rawValue, area: Tokens.AreaKey($0.area), title: $0.title) }, joins: joins)
        }
        let waitingThings = Views.waiting(state)
        // Undated things picked for today (the core's pickedFor), quiet, after the stacks.
        let picked = state.things.filter { $0.pickedFor == now.day && $0.state == .open && $0.work == nil && $0.group == nil && $0.deadline == nil }.map { t in
            (t, RowModel(id: t.id.rawValue, area: Tokens.AreaKey(t.area), title: t.title, facts: display.since[t.id.rawValue] ?? "", form: .quiet))
        }
        // §93: with relations on, today's rows and the picks are one list for the runs' sake (the pinned work is left
        // out: a run after it shows its earlier-elsewhere corner).
        if relations {
            let joined = HomeData.joinToday(rows, picked, in: state)
            today = joined.today
            picks = joined.picks
        } else {
            today = rows.map(\.1)
            picks = picked.map(\.1)
        }
        let (rest, restJoins) = HomeData.stack(waitingThings.filter { $0.pickedFor == nil }, in: state, relations: relations)
        waiting = rest.isEmpty ? nil : GroupModel(id: "waiting", name: String(localized: "stack.waiting"),
                                                    areas: rest.map { Tokens.AreaKey($0.area) }, count: rest.count,
                                                    items: rest.map { (id: $0.id.rawValue, area: Tokens.AreaKey($0.area), title: $0.title) }, joins: restJoins)
        let yesterday = now.day.adding(days: -1)
        let closed = Views.history(state).first { $0.day == yesterday }?.things.count ?? 0
        closedYesterday = closed == 0 ? nil : String(localized: "home.closedYesterday")
        // Önümüzde: one stack per later day 1…6 that holds things (prototype model → coming).
        ahead = (1...6).compactMap { n -> GroupModel? in
            let day = now.day.adding(days: n)
            let found = DayView.things(state, on: day, today: now.day).filter { $0.kind != .fixed && $0.work == nil }
            guard !found.isEmpty else { return nil }
            let (ts, joins) = HomeData.stack(found, in: state, relations: relations)
            return GroupModel(id: "day:" + day.iso, name: n == 1 ? String(localized: "day.tomorrow") : Words.capitalized(Words.weekdayLong(day)),
                              areas: ts.map { Tokens.AreaKey($0.area) }, count: ts.count,
                              items: ts.map { (id: $0.id.rawValue, area: Tokens.AreaKey($0.area), title: $0.title) }, joins: joins)
        }
    }

    /// The deadline's word beside its leaf; nil once its day has passed: the leaf already shows that day, and no status
    /// word is said (decision log, the rolled thing; lead 12 Dec: "geçti" goes).
    static func dueWord(_ d: Deadline, now: Now) -> String? {
        switch Views.deadlineFact(d, now: now) {
        case .daysLeft(0): return d.time.map { Words.time($0, on: d.day) } ?? String(localized: "day.today")
        case .daysLeft(let n): return String(localized: "due.days \(n)")
        case .passed: return nil
        }
    }

    static func row(_ t: Thing, now: Now) -> RowModel {
        let area = Tokens.AreaKey(t.area)
        var form: RowModel.Form = .open
        if let d = t.deadline, case .passed = Views.deadlineFact(d, now: now) { form = .passed }
        if t.deadline == nil && t.when == .none { form = .quiet }
        var note: String? = nil
        switch t.state {
        case .done: form = .done; note = String(localized: "row.note.done")
        case .dropped: form = .dropped; note = String(localized: "row.note.dropped")
        default: break
        }
        // A time or part of day that passed on an earlier day: when it was, after the area word (decision log §69).
        let passed = Home.detail(t, now: now).compactMap { d -> String? in
            if case .passed(let day, let offset, let time, let part) = d { return Words.passed(day, offset: offset, time: time, part: part) }
            return nil
        }.first ?? ""
        return RowModel(id: t.id.rawValue, area: area, title: t.title, facts: passed, form: form,
                        hour: t.deadline.flatMap { dueWord($0, now: now) },
                        leaf: t.deadline.map { (Words.weekdayShort($0.day), Words.dayNumber($0.day)) }, note: note)
    }

    static func pinned(_ t: Thing, now: Now) -> PinnedWork {
        let w = t.work!, area = Tokens.AreaKey(t.area)
        let sorted = w.shares.sorted { $0.day < $1.day }
        let segs: [(PinnedWork.Kind, Double)] = sorted.map { s in
            (s.day < now.day ? .done : s.day == now.day ? .today : .later, s.amount)
        }
        // Open form labels: earlier days fold into one "önce n" column, then today, then each later day.
        let before = sorted.filter { $0.day < now.day }.reduce(0) { $0 + $1.amount }
        var columns: [PinnedWork.Column] = before > 0 ? [.init(kind: .done, amount: before, label: String(localized: "work.before"))] : []
        for s in sorted where s.day >= now.day {
            columns.append(.init(kind: s.day == now.day ? .today : .later, amount: s.amount,
                                 label: s.day == now.day ? String(localized: "band.today") : Words.weekdayShort(s.day)))
        }
        let todayShare = w.shares.first { $0.day == now.day }
        let step = w.stepNames.first ?? t.title
        let share = RowModel(id: "share:" + t.id.rawValue, area: area, title: step,
                             facts: [t.title, todayShare.map { String(localized: "detail.shareToday \(Words.amount($0.amount - $0.done, w.unit))") } ?? ""]
                                .filter { !$0.isEmpty }.joined(separator: " · "),
                             form: .open)
        let dueLine = t.deadline.map { d in
            d.time.map { String(localized: "band.due.time \(Words.weekday(d.day)) \(Words.time($0, on: d.day))") }
                ?? String(localized: "band.due.day \(Words.weekday(d.day))")
        } ?? ""
        return PinnedWork(id: t.id.rawValue, area: area, title: t.title, due: t.deadline.flatMap { dueWord($0, now: now) } ?? "",
                          leaf: t.deadline.map { (Words.weekdayShort($0.day), Words.dayNumber($0.day)) },
                          segments: segs.map { (kind: $0.0, amount: $0.1) }, share: share, doneAmount: w.done, unit: w.unit, dueLine: dueLine,
                          columns: columns)
    }
}

extension Words {
    /// A count in words, as the prototype says it ("dört", "üç").
    /// One spell-out formatter (making one opens an ICU rule set: ~7 % of a stage open's main-thread spike when it was
    /// made per call; `string(from:)` is thread-safe).
    private static let spellOut: NumberFormatter = { let f = NumberFormatter(); f.numberStyle = .spellOut; f.locale = Words.textLocale; return f }()
    static func spelled(_ n: Int) -> String {
        spellOut.string(from: NSNumber(value: n)) ?? "\(n)"
    }
    static func weekdayShort(_ day: Day) -> String {
        guard let d = calendar.date(day) else { return day.iso }
        return d.formatted(Date.FormatStyle(locale: Words.textLocale, timeZone: calendar.timeZone).weekday(.abbreviated))
    }
    static func weekdayLong(_ day: Day) -> String {
        guard let d = calendar.date(day) else { return day.iso }
        return d.formatted(Date.FormatStyle(locale: Words.textLocale, timeZone: calendar.timeZone).weekday(.wide))
    }
    /// "23–27 Kasım" (one month) or "30 Kasım – 4 Aralık".
    static func range(_ a: Day, _ b: Day) -> String {
        guard let da = calendar.date(a), let db = calendar.date(b) else { return a.iso }
        let tz = calendar.timeZone
        if a.month == b.month { return dayNumber(a) + "–" + db.formatted(Date.FormatStyle(locale: Words.textLocale, timeZone: tz).day().month(.wide)) }
        return da.formatted(Date.FormatStyle(locale: Words.textLocale, timeZone: tz).day().month(.wide)) + " – " + db.formatted(Date.FormatStyle(locale: Words.textLocale, timeZone: tz).day().month(.wide))
    }
    /// The first letter upper-cased in the app's locale ("beş teslim" → "Beş teslim").
    static func capitalized(_ s: String) -> String {
        guard let f = s.first else { return s }
        return String(f).uppercased(with: Words.textLocale) + s.dropFirst()
    }
    static func dayNumber(_ day: Day) -> String {
        guard let d = calendar.date(day) else { return day.iso }
        return d.formatted(Date.FormatStyle(locale: Words.textLocale, timeZone: calendar.timeZone).day())
    }
}
