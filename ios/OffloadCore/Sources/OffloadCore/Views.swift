/// A group by meaning ("Ev · 3"). Derived from the things' `group` names; never stored.
public struct ThingGroup: Hashable, Sendable {
    public var name: String
    public var ids: [ThingID]
}

/// The five states a row's mark can show (SPEC pass 5). There is no overdue state.
public enum MarkState: String, Hashable, Sendable {
    case open, done, dropped, undated, shareClosed
}

/// A deadline as a plain fact: days left (0 = today), or days since it passed.
public enum DeadlineFact: Hashable, Sendable {
    case daysLeft(Int)
    case passed(daysAgo: Int)
}

public enum Views {
    /// Groups with at least two open things, in capture order.
    public static func groups(_ state: OffloadState) -> [ThingGroup] {
        var order: [String] = []
        var ids: [String: [ThingID]] = [:]
        for t in state.things where t.state == .open {
            guard let g = t.group else { continue }
            if ids[g] == nil { order.append(g) }
            ids[g, default: []].append(t.id)
        }
        return order.compactMap { ids[$0]!.count >= 2 ? ThingGroup(name: $0, ids: ids[$0]!) : nil }
    }

    /// "Bekleyenler": open things with no day, no deadline and no measure, in capture order. One that was said
    /// in order with a thing that has a place is shown there instead (`Order.carrier`).
    public static func waiting(_ state: OffloadState) -> [Thing] {
        state.things.filter { $0.state == .open && $0.kind == .thing && !Order.hasPlace($0) && Order.carrier(of: $0, in: state) == nil }
    }

    /// Open things with a deadline, nearest first (the strip).
    public static func deadlines(_ state: OffloadState) -> [Thing] {
        state.things.filter { $0.state == .open && $0.deadline != nil }
            .sorted { ($0.deadline!.day, $0.deadline!.time?.minutes ?? 1440, $0.id) < ($1.deadline!.day, $1.deadline!.time?.minutes ?? 1440, $1.id) }
    }

    /// Closed things by the day they closed, newest day first. Done things never vanish.
    public static func history(_ state: OffloadState) -> [(day: Day, things: [Thing])] {
        let closed = state.things.filter { $0.state != .open && $0.closedOn != nil }
        return Dictionary(grouping: closed) { $0.closedOn! }.sorted { $0.key > $1.key }.map { (day: $0.key, things: $0.value) }
    }

    public static func mark(_ t: Thing, today: Day) -> MarkState {
        switch t.state {
        case .done: return .done
        case .dropped: return .dropped
        case .open:
            if t.work?.share(on: today)?.status == .closed { return .shareClosed }
            return t.schedule == .none && t.deadline == nil && t.work == nil ? .undated : .open
        }
    }

    public static func deadlineFact(_ d: Deadline, now: Now) -> DeadlineFact {
        let left = now.day.days(until: d.day)
        if left < 0 || left == 0 && (d.time.map { $0 < now.time } ?? false) { return .passed(daysAgo: -left) }
        return .daysLeft(left)
    }
}
