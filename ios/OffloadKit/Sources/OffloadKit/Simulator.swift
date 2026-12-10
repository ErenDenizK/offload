import Foundation
import OffloadCore

/// What a batch of operations would change, computed by the core on a copy. Nothing is applied.
public struct Draft: Hashable, Sendable {
    /// Also the utterance id the batch is applied under, so applying twice changes nothing.
    public var id: String
    public var ops: [Op]
    /// Hash of the state it was simulated on; a different state means "simulate again".
    public var stateHash: UInt64
    public var effect: Effect
    /// The ops' own rejections and date questions (a proposal is only made from a clean draft).
    public var rejected: [Int: OpError]
    public var questions: [DateQuestion]
    public var isClean: Bool { rejected.isEmpty && questions.isEmpty }
}

/// The visible effect of a draft: one row per thing that changes, and the days whose load changes.
public struct Effect: Hashable, Sendable {
    public var rows: [EffectRow]
    public var days: [DayLoad]
    /// Things changed although no op named them (another work re-planned, for instance).
    public var unnamed: [ThingID]
    /// Hours of open works that no longer fit before their deadlines, beyond what already did not fit.
    public var newlyUnplaced: Double
    /// A fixed entry that now overlaps another on its day.
    public var newOverlap: Bool
    /// Works taken off today (not_today) whose hours the app spread over other days he did not choose.
    public var spread: [ThingID] = []

    /// The effect gate: a capture that would do more than he said becomes a proposal.
    public var needsConsent: Bool { !unnamed.isEmpty || newlyUnplaced > 0 || newOverlap || !spread.isEmpty }

    /// Every reason for his yes can be read in the rows (a thing he did not name, a work spread over days).
    /// Hours that no longer fit and an overlap are in no row: only a line in words can tell him those.
    public var showsItsReasons: Bool { newlyUnplaced == 0 && !newOverlap }
}

public struct EffectRow: Hashable, Sendable {
    public enum Change: Hashable, Sendable {
        case added
        case closed
        case dropped
        case reopened
        case when(from: When, to: When)
        case deadline(from: Deadline?, to: Deadline?)
        /// Open shares from today on, by day, before and after.
        case shares(from: [Day: Double], to: [Day: Double])
        case edited
    }

    public var id: ThingID
    public var title: String
    public var change: Change
}

public struct DayLoad: Hashable, Sendable {
    public var day: Day
    /// Share hours plus timed entries.
    public var before: Double
    public var after: Double
}

public enum Simulator {
    /// Dry-runs `ops` against `state` at `now`. Time alone moving the plan is not counted as an
    /// effect: both sides are compared after settling at `now`.
    public static func simulate(_ ops: [Op], on state: OffloadState, now: Now, id: String,
                                dates: any DateResolver = TableDateResolver(.mixed), settings: DaySettings = .init()) -> Draft {
        let before = Reducer.settle(state, now: now, settings: settings)
        let out = Reducer.reduce(before, ops, now: now, dates: dates, settings: settings)
        let after = out.state
        let named = Set(out.applied.compactMap(\.action.target))
        let rows = rows(from: before, to: after, today: now.day)
        let old = Set(before.things.map(\.id))
        let unnamed = rows.map(\.id).filter { old.contains($0) && !named.contains($0) }
        let days = (0..<14).map { now.day.adding(days: $0) }.compactMap { d -> DayLoad? in
            let b = load(before, d, now, settings), a = load(after, d, now, settings)
            return abs(a - b) > 1e-9 ? DayLoad(day: d, before: b, after: a) : nil
        }
        let unplaced = { (s: OffloadState) in
            s.things.filter { $0.state == .open }.compactMap(\.work).reduce(0) { $0 + $1.unplaced(from: now.day) }
        }
        // not_today on a work: the app, not he, picks the days its hours go to (decision log §54: code decides by effect).
        let spread = out.applied.compactMap { op -> ThingID? in
            guard case .notToday(let id) = op.action, before[id]?.work != nil else { return nil }
            return rows.contains { r in
                if r.id == id, case .shares(_, let to) = r.change { return to.keys.contains { $0 > now.day } }
                return false
            } ? id : nil
        }
        let effect = Effect(rows: rows, days: days, unnamed: unnamed, newlyUnplaced: max(0, unplaced(after) - unplaced(before)),
                            newOverlap: overlaps(after, now: now, settings: settings) > overlaps(before, now: now, settings: settings),
                            spread: spread)
        return Draft(id: id, ops: ops, stateHash: hash(state), effect: effect, rejected: out.rejected, questions: out.questions)
    }

    /// One row per thing that differs between two states: added, or how it changed.
    public static func rows(from before: OffloadState, to after: OffloadState, today: Day) -> [EffectRow] {
        let old = Dictionary(uniqueKeysWithValues: before.things.map { ($0.id, $0) })
        return after.things.compactMap { t in
            guard let o = old[t.id] else { return EffectRow(id: t.id, title: t.title, change: .added) }
            return o == t ? nil : EffectRow(id: t.id, title: t.title, change: change(o, t, today: today))
        }
    }

    /// Applies a draft as one utterance (idempotent by its id).
    public static func apply(_ draft: Draft, to state: OffloadState, now: Now, dates: any DateResolver = TableDateResolver(.mixed)) -> Outcome {
        Reducer.reduce(state, draft.ops, now: now, utterance: draft.id, dates: dates)
    }

    static func change(_ o: Thing, _ t: Thing, today: Day) -> EffectRow.Change {
        if o.state != t.state {
            switch t.state {
            case .done: return .closed
            case .dropped: return .dropped
            case .open: return .reopened
            }
        }
        if o.schedule != t.schedule { return .when(from: o.schedule, to: t.schedule) }
        if o.deadline != t.deadline { return .deadline(from: o.deadline, to: t.deadline) }
        let shares = { (w: Work?) in
            Dictionary(uniqueKeysWithValues: (w?.shares ?? []).filter { $0.status == .open && $0.day >= today }.map { ($0.day, $0.amount) })
        }
        if shares(o.work) != shares(t.work) { return .shares(from: shares(o.work), to: shares(t.work)) }
        return .edited
    }

    static func load(_ s: OffloadState, _ d: Day, _ now: Now, _ settings: DaySettings) -> Double {
        let summary = DayView.summary(s, on: d, now: now, settings: settings)
        return summary.shareHours + summary.entryHours
    }

    static func overlaps(_ s: OffloadState, now: Now, settings: DaySettings) -> Int {
        (0..<14).reduce(0) { n, k in
            let fixed = DayView.entries(s, on: now.day.adding(days: k), settings: settings).filter { $0.kind == .fixed }
            var count = 0
            for (i, a) in fixed.enumerated() { for b in fixed[(i + 1)...] where b.start.minutes < a.end { count += 1 } }
            return n + count
        }
    }

    /// FNV-1a over the state's sorted-key JSON: equal states give equal hashes on every run.
    public static func hash(_ s: OffloadState) -> UInt64 {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys]
        let data = (try? e.encode(s)) ?? Data()
        var h: UInt64 = 0xcbf2_9ce4_8422_2325
        for b in data { h = (h ^ UInt64(b)) &* 0x100_0000_01b3 }
        return h
    }
}
