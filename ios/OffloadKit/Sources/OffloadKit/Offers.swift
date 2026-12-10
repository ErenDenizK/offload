import OffloadCore

/// Quiet C (assistant.md §5): at most one offer when the app opens, decided by code from the plan's
/// facts (the same facts as the header), never by a model and never from his words.
public struct Offer: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        /// A deadline on the header day whose work no longer fits before it.
        case deadlineDoesNotFit(title: String)
        /// The header day does not hold what is on it; the draft moves one thing to the next day.
        case dayDoesNotFit(moving: String)
        /// Something with a date passed while the app was closed (a plain fact, once).
        case passedWhileAway(title: String)

        var isDayDoesNotFit: Bool { if case .dayDoesNotFit = self { return true } else { return false } }
    }

    public var kind: Kind
    public var day: Day
    /// A ready move, simulated; nil when the only answer is to talk it through ("Başka").
    public var draft: Draft?
    /// Shown at most once per offer per day.
    public var key: String
}

public enum Offers {
    /// First match wins. `lastSeen` is the last time the app was open.
    public static func first(_ state: OffloadState, now: Now, lastSeen: Now?, settings: DaySettings = .init()) -> Offer? {
        let (day, _) = DayView.headerDay(now, settings: settings)
        // 1. A deadline that day whose work does not fit.
        if let t = Views.deadlines(state).first(where: { $0.deadline!.day == day && $0.kind == .thing && ($0.work?.unplaced(from: now.day) ?? 0) > 0 }) {
            return Offer(kind: .deadlineDoesNotFit(title: t.title), day: day, draft: nil, key: "deadline-\(t.id)-\(day)")
        }
        // 2. The day does not fit: offer to move one thing on. No move, no offer (the header says it already).
        if Home.header(state, now: now, settings: settings).header == .tooMuch, let (t, action) = movable(state, on: day, now: now) {
            let draft = Simulator.simulate([Op(action)], on: state, now: now, id: "offer-\(day)-\(t.id)", settings: settings)
            if draft.isClean {
                return Offer(kind: .dayDoesNotFit(moving: t.title), day: day, draft: draft, key: "day-\(day)")
            }
        }
        // 3. A date passed while he was away.
        if let seen = lastSeen, seen.day < now.day,
           let t = Views.deadlines(state).first(where: { $0.deadline!.day >= seen.day && $0.deadline!.day < now.day }) {
            return Offer(kind: .passedWhileAway(title: t.title), day: now.day, draft: nil, key: "passed-\(t.id)")
        }
        return nil
    }

    /// The thing to move off a full day: the latest small thing planned that day (not due that day),
    /// else the work with the largest open share that day.
    static func movable(_ state: OffloadState, on day: Day, now: Now) -> (Thing, Action)? {
        let onDay = DayView.things(state, on: day, today: now.day)
        if let t = onDay.last(where: { $0.work == nil && $0.schedule.day.map { $0 <= day } == true && $0.deadline.map { $0.day > day } ?? true }) {
            if day == now.day { return (t, .notToday(t.id)) }
            switch t.schedule {
            case .time(_, let time): return (t, .move(t.id, .time(day.adding(days: 1), time)))
            case .day(_, let p): return (t, .move(t.id, .day(day.adding(days: 1), part: p)))
            case .none, .weekly: return nil
            }
        }
        if day == now.day, let t = onDay.filter({ $0.work != nil }).max(by: { ($0.work!.share(on: day)?.amount ?? 0) < ($1.work!.share(on: day)?.amount ?? 0) }) {
            return (t, .notToday(t.id))
        }
        return nil
    }
}
