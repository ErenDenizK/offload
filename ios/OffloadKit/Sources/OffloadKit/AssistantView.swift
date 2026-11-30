import Foundation
import OffloadCore

/// The compact picture the assistant reads (docs/research/assistant.md §4): one JSON line per day
/// for the coming days, then deadlines, works, waiting things and things closed today. It also
/// returns every id it showed: the assistant can only touch ids it was shown.
public enum AssistantView {
    public static let days = 14
    public static let maxThings = 60
    public static let maxWaiting = 15

    public struct Rendered: Hashable, Sendable {
        public var lines: [String]
        public var ids: Set<ThingID>
    }

    public static func render(_ state: OffloadState, now: Now, from: Day? = nil, through: Day? = nil,
                              settings: DaySettings = .init()) -> Rendered {
        let start = from ?? now.day
        let end = through ?? now.day.adding(days: days - 1)
        var lines: [String] = []
        var ids: Set<ThingID> = []
        var shown = 0
        var d = start
        while d <= end && start.days(until: d) < 62 {
            let s = DayView.summary(state, on: d, now: now, settings: settings)
            var o: [String: JSONValue] = ["day": .string(d.iso), "weight": .string(s.weight.rawValue),
                                          "free_hours": .number(round2(s.freeHours)), "share_hours": .number(s.shareHours)]
            if !s.entries.isEmpty {
                o["fixed"] = .array(s.entries.map { e in
                    .object(["id": .string(e.id.rawValue), "title": .string(e.title), "start": .string(e.start.hhmm),
                             "end": .string(ClockTime(hour: min(23, e.end / 60), minute: e.end >= 1440 ? 59 : e.end % 60)!.hhmm)])
                })
                ids.formUnion(s.entries.map(\.id))
            }
            let things = DayView.things(state, on: d, today: now.day)
            if !things.isEmpty && shown < maxThings {
                let take = things.prefix(maxThings - shown)
                o["things"] = .array(take.map { Prompt.compact($0, today: now.day) })
                ids.formUnion(take.map(\.id))
                shown += take.count
            }
            lines.append(Prompt.encodeLine(.object(o)))
            d = d.adding(days: 1)
        }
        guard from == nil else { return Rendered(lines: lines, ids: ids) }
        func section(_ name: String, _ things: [Thing]) {
            guard !things.isEmpty else { return }
            lines.append(Prompt.encodeLine(.object([name: .array(things.map { Prompt.compact($0, today: now.day) })])))
            ids.formUnion(things.map(\.id))
        }
        section("deadlines", Views.deadlines(state))
        let works = state.things.filter { $0.state == .open && $0.work != nil }
        if !works.isEmpty {
            lines.append(Prompt.encodeLine(.object(["works": .array(works.map { t in
                .object(["id": .string(t.id.rawValue), "title": .string(t.title), "total": .number(t.work!.total),
                         "done": .number(t.work!.done), "unplaced": .number(t.work!.unplaced(from: now.day))])
            })])))
            ids.formUnion(works.map(\.id))
        }
        section("waiting", Array(Views.waiting(state).prefix(maxWaiting)))
        section("closed_today", state.things.filter { $0.state != .open && $0.closedOn == now.day })
        return Rendered(lines: lines, ids: ids)
    }

    /// One thing in full, for the `thing` tool.
    public static func detail(_ t: Thing, now: Now) -> String {
        var line = Prompt.compact(t, today: now.day)
        if case .object(var o) = line {
            if let n = t.note { o["note"] = .string(n) }
            if let w = t.work {
                o["shares"] = .array(w.shares.map { .object(["day": .string($0.day.iso), "amount": .number($0.amount),
                                                             "done": .number($0.done), "status": .string($0.status.rawValue)]) })
                if !w.stepNames.isEmpty { o["steps"] = .array(w.stepNames.map(JSONValue.string)) }
            }
            line = .object(o)
        }
        return Prompt.encodeLine(line)
    }

    static func round2(_ x: Double) -> Double { (x * 100).rounded() / 100 }
}
