import Foundation
import OffloadCore

// Notifications that ask (decision log §91, docs/research/asking_notifications_proposal_2026-12-10.md).
// The shelf notices, once, the one thing that time alone made untrue, and offers the fix in one tap;
// silence is an answer too. Everything here is decided by rule: the answer arrives offline, perhaps on a
// locked phone, and must be the same every time.

/// One button of an ask. The raw value is the notification action identifier the app registers.
public enum AskAction: String, Hashable, Codable, Sendable {
    /// "Yarına al": the thing moves to the same time tomorrow (and gets a reminder there).
    case tomorrow = "ask.tomorrow"
    /// "Kapat": the thing is closed.
    case close = "ask.close"
    /// "Ertesi güne al": the opening offer's own move, off the full day.
    case move = "ask.move"
    /// "Kalsın": nothing changes; that day's question counts as answered.
    case leave = "ask.leave"
}

/// What an ask says, as a key with its arguments; the app's String Catalog gives the words (as with `ReminderLine`).
public enum AskLine: Hashable, Sendable {
    /// "Dişçiyi ara duruyor. Yarın 11:00 olsun mu?"
    case stillHere(title: String, time: ClockTime)
    /// "Yarına hepsi sığmıyor. Fatura öde ertesi güne alayım mı?"
    case tomorrowDoesNotFit(moving: String)
}

/// The one ask to have pending: when it fires, about which thing, what it says and what its two buttons do.
/// It is also what is stored until it is answered or passes, so an answer is checked against exactly what was asked.
public struct PlannedAsk: Hashable, Codable, Sendable {
    public enum Kind: String, Hashable, Codable, Sendable, CaseIterable {
        /// A plain thing he gave an hour, still open, whose reminder at that hour got no answer.
        case passed
        /// Tomorrow does not hold what is on it, and one small thing can move on.
        case full

        /// The notification category the app registers for this kind.
        public var category: String { "ask." + rawValue }
        /// The two buttons, in order.
        public var actions: [AskAction] { self == .passed ? [.tomorrow, .close] : [.move, .leave] }
    }

    /// Stable: `a-<day>-<kind>-<thingID>-<hash>`; the same state gives the same id, and a changed
    /// title or move gives a new one (the hash is of what the ask says and does).
    public var id: String
    public var kind: Kind
    /// The fire day and wall-clock time in Core's calendar: always the day it was planned on, at the evening slot.
    public var day: Day
    public var time: ClockTime
    /// The fire instant in the calendar passed to `plan`.
    public var fireDate: Date
    public var thing: ThingID
    /// The thing's title and place when the ask was planned: an answer applies only while both still hold.
    public var title: String
    public var from: When
    /// Where "Yarına al" or "Ertesi güne al" puts it.
    public var to: When

    public var line: AskLine {
        if kind == .passed, case .time(_, let clock) = to { return .stillHere(title: title, time: clock) }
        return .tomorrowDoesNotFit(moving: title)
    }
    public var actions: [AskAction] { kind.actions }
    /// Every ask is delivered silently (`.passive`, no sound).
    public var passive: Bool { true }

    /// True from its fire time on: it can no longer be withdrawn or replaced, only answered or let pass.
    func fired(_ now: Now) -> Bool { (day, time) <= (now.day, now.time) }
}

/// What the next open shows about an answer given from a notification: one line, with "Geri al" while
/// `Session.canUndoAsk`. An ask that was not answered, or answered "Kalsın", never makes one.
public struct AskNotice: Hashable, Codable, Sendable {
    public enum Result: String, Hashable, Codable, Sendable {
        /// "Dişçiyi ara: bildirimden kapattım."
        case closed
        /// "Fatura öde: bildirimden taşıdım."
        case moved
        /// "Fatura öde için bildirimdeki soru eskimişti; bir şey değiştirmedim."
        case stale
    }

    /// The ask's id.
    public var id: String
    public var result: Result
    public var title: String
    /// The day the answer was given; "Geri al" never crosses its midnight.
    public var day: Day
    /// The things as they were before the answer: all an undo needs, and all of it that is stored.
    var before: [Thing] = []
    /// The first day an open showed the line; an open on a later day removes it.
    var shownOn: Day?
}

/// The small record the limits need, kept in the snapshot. An ask that was not answered leaves a `Sent`
/// row with no answer and one count in `quiet`; nothing the screen ever shows.
public struct AskHistory: Hashable, Codable, Sendable {
    public enum Answer: String, Hashable, Codable, Sendable {
        case applied, declined, stale
    }

    /// One ask that reached its fire time. `answer` is nil when it passed without one.
    public struct Sent: Hashable, Codable, Sendable {
        public var day: Day
        public var kind: PlannedAsk.Kind
        public var thing: ThingID
        public var answer: Answer?

        public init(day: Day, kind: PlannedAsk.Kind, thing: ThingID, answer: Answer? = nil) {
            self.day = day
            self.kind = kind
            self.thing = thing
            self.answer = answer
        }
    }

    /// "Sonra" on a thing's reminder: he answered it, and its one repeat comes an hour after `time`.
    public struct Snooze: Hashable, Codable, Sendable {
        public var thing: ThingID
        public var day: Day
        public var time: ClockTime

        public init(thing: ThingID, day: Day, time: ClockTime) {
            self.thing = thing
            self.day = day
            self.time = time
        }
    }

    /// "Sana sorabilirim". Off until he turns it on: asking is a step further than telling (§91).
    public var on: Bool
    /// The ask the app has scheduled, or the one that fired and waits for an answer or the next open.
    public var pending: PlannedAsk?
    /// Every ask that fired, oldest first. Kept whole: "one ask per thing, ever" needs all of it.
    public var sent: [Sent]
    /// Per kind (its raw value): how many asks in a row passed unanswered or got "Kalsın".
    public var quiet: [String: Int]
    /// Today's "Sonra" answers.
    public var snoozed: [Snooze]
    public var notice: AskNotice?

    public init(on: Bool = false, pending: PlannedAsk? = nil, sent: [Sent] = [], quiet: [String: Int] = [:], snoozed: [Snooze] = [],
                notice: AskNotice? = nil) {
        self.on = on
        self.pending = pending
        self.sent = sent
        self.quiet = quiet
        self.snoozed = snoozed
        self.notice = notice
    }

    /// An ask about that full day was answered, yes or no: the opening offer about it stays away.
    func answeredFull(_ day: Day) -> Bool {
        sent.contains { $0.kind == .full && $0.day.adding(days: 1) == day && ($0.answer == .applied || $0.answer == .declined) }
    }
}

/// Whether to ask him something this evening (decision log §91): a pure function from state to at most
/// one ask, like `ReminderPlan`. The Session calls it after every change and keeps the result
/// (`Session.ask`); the app schedules that one request and nothing else.
public enum AskPlan {
    /// The one slot of a day: this long before the night starts (20:30 by default).
    public static let slotBeforeNight = 90
    /// A thing's hour must lie at least this long before the slot.
    public static let hourBeforeSlot = 60
    /// A reminder this close to the slot (in minutes, inclusive) leaves the evening to the reminder.
    public static let clearMinutes = 30
    /// At most this many asks in any seven days.
    public static let perWeek = 3
    /// This many asks of a kind in a row unanswered or declined turn the kind off.
    public static let quietAfter = 3
    /// The app's "Sonra" repeat comes this long after the tap.
    public static let snoozeMinutes = 60

    /// The slot's wall-clock time, or nil when the settings leave no room for it inside his day.
    /// It is never in the night window and never before the day starts.
    public static func slot(_ day: DaySettings = .init()) -> ClockTime? {
        let m = day.nightStart.minutes - slotBeforeNight
        guard m >= max(day.dayStart.minutes, day.nightEnd.minutes) else { return nil }
        return ClockTime(hour: m / 60, minute: m % 60)
    }

    /// The ask to have pending at `now`, or nil. Only ever for today's slot, and only while it is still ahead.
    /// `reminders` are the reminder page's settings (asks need reminders on: the first kind is about a
    /// reminder that got no answer); `shownOffers` are the Session's opening offers shown today.
    public static func plan(_ state: OffloadState, now: Now, history: AskHistory, reminders: ReminderSettings,
                            shownOffers: [String] = [], day: DaySettings = .init(), calendar: Calendar = .offload) -> PlannedAsk? {
        guard history.on, reminders.enabled, let slot = slot(day), now.time < slot else { return nil }
        // One that fired waits for his answer or his next open: never a second beside it.
        if let p = history.pending, p.fired(now) { return nil }
        let today = now.day, tomorrow = today.adding(days: 1)
        guard !history.sent.contains(where: { $0.day == today }),
              history.sent.filter({ $0.day > today.adding(days: -7) && $0.day <= today }).count < perWeek,
              let fire = calendar.date(today, slot) else { return nil }

        // The slot must be free: no fixed entry over it, no reminder (or "Sonra" repeat) within 30 minutes of it.
        if DayView.entries(state, on: today, settings: day).contains(where: { $0.kind == .fixed && $0.start <= slot && slot.minutes < $0.end }) { return nil }
        // Today's whole reminder plan, not only what is still ahead: which reminders his things were given today.
        let todays = ReminderPlan.plan(state, now: Now(day: today, time: ClockTime(hour: 0, minute: 0)!), settings: reminders, day: day, calendar: calendar)
            .filter { $0.day == today }
        let snoozed = history.snoozed.filter { $0.day == today }
        let near = { (m: Int) in abs(m - slot.minutes) <= clearMinutes }
        if todays.contains(where: { near($0.time.minutes) }) || snoozed.contains(where: { near($0.time.minutes + snoozeMinutes) }) { return nil }

        let asked = Set(history.sent.map(\.thing))
        func make(_ kind: PlannedAsk.Kind, _ t: Thing, to: When) -> PlannedAsk? {
            let hash = ReminderPlan.fnv1a([kind.rawValue, t.id.rawValue, t.title, key(t.schedule), key(to)].joined(separator: "\u{1E}"))
            let ask = PlannedAsk(id: "a-\(today.iso)-\(kind.rawValue)-\(t.id.rawValue)-\(hash)", kind: kind, day: today, time: slot, fireDate: fire,
                                 thing: t.id, title: t.title, from: t.schedule, to: to)
            // Both buttons must be able to do exactly what they say, and nothing else.
            return kind.actions.allSatisfy { ops(for: $0, of: ask, in: state, now: now, day: day) != nil } ? ask : nil
        }

        // 1. A passed hour goes first: it has no other way back (a passed hour is never reminded again),
        // while a full tomorrow still meets him as the opening offer.
        if history.quiet[PlannedAsk.Kind.passed.rawValue, default: 0] < quietAfter {
            let candidates = state.things.compactMap { t -> (ClockTime, Thing)? in
                guard t.state == .open, t.kind == .thing, t.work == nil, case .time(let d, let clock) = t.schedule, d == today,
                      clock.minutes <= slot.minutes - hourBeforeSlot,
                      // Tomorrow at that hour must not lie past its own deadline.
                      t.deadline.map({ $0.day > tomorrow }) ?? true,
                      !asked.contains(t.id), !snoozed.contains(where: { $0.thing == t.id }),
                      // It was told at its hour, alone, with "Kapat" and "Sonra": not silenced by him, not merged, not cut by the day's cap.
                      todays.contains(where: { $0.closable && $0.things == [t.id] }) else { return nil }
                return (clock, t)
            }.sorted { ($0.0, $0.1.id) < ($1.0, $1.1.id) }
            for (clock, t) in candidates {
                if let ask = make(.passed, t, to: .time(tomorrow, clock)) { return ask }
            }
        }

        // 2. Tomorrow does not fit: exactly what the opening offer would say tonight, with its own move.
        if history.quiet[PlannedAsk.Kind.full.rawValue, default: 0] < quietAfter,
           let offer = Offers.first(state, now: Now(day: today, time: day.nightStart), lastSeen: nil, settings: day),
           case .dayDoesNotFit = offer.kind, !shownOffers.contains(offer.key + "@" + today.iso),
           let ops = offer.draft?.ops, ops.count == 1, case .move(let id, let to) = ops[0].action,
           let t = state[id], !asked.contains(id) {
            return make(.full, t, to: to)
        }
        return nil
    }

    /// The operations an answer stands for now: empty for "Kalsın", nil when the question has gone out of
    /// date. An answer changes one plain thing and nothing else: the thing must be open and where and what
    /// it was when asked, a move's target must still be ahead, and the effect must be that one row (so
    /// never a work, never a share re-planned by it, never a drop).
    static func ops(for action: AskAction, of ask: PlannedAsk, in state: OffloadState, now: Now, day: DaySettings = .init()) -> [Op]? {
        guard ask.kind.actions.contains(action) else { return nil }
        if action == .leave { return [] }
        guard let t = state[ask.thing], t.state == .open, t.kind == .thing, t.work == nil, t.title == ask.title, t.schedule == ask.from else { return nil }
        let op: Op, change: EffectRow.Change
        if action == .close {
            op = Op(.close(t.id))
            change = .closed
        } else {
            switch ask.to {
            case .time(let d, let clock): guard (d, clock) > (now.day, now.time) else { return nil }
            case .day(let d, _): guard d > now.day else { return nil }
            case .none, .weekly: return nil
            }
            // "Tomorrow is too full" is a question about a day that has not passed.
            if ask.kind == .full, let d = ask.from.day, d < now.day { return nil }
            op = Op(.move(t.id, ask.to))
            change = .when(from: ask.from, to: ask.to)
        }
        let draft = Simulator.simulate([op], on: state, now: now, id: "ask-" + ask.id, settings: day)
        guard draft.isClean, !draft.effect.needsConsent, draft.effect.rows == [EffectRow(id: t.id, title: t.title, change: change)] else { return nil }
        return [op]
    }

    private static func key(_ w: When) -> String {
        switch w {
        case .none: return "none"
        case .day(let d, let part): return "day \(d.iso) \(part?.rawValue ?? "")"
        case .time(let d, let clock): return "time \(d.iso) \(clock.hhmm)"
        case .weekly(let w, let clock): return "weekly \(w.rawValue) \(clock.hhmm)"
        }
    }
}
