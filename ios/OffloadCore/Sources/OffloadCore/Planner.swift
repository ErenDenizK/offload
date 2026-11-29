/// Spreads what is left of a work over days. Pure and deterministic.
///
/// Rules (docs/spread_work_model.md):
/// - shares come in granules (half an hour, or one step), so no share is smaller than one granule;
/// - an existing plan is kept as far as it still fits, so a re-plan moves as little as possible;
/// - what is missing goes to the lightest day first (ties: the earliest);
/// - what is too much comes off the farthest day first;
/// - no day goes over its capacity. What does not fit is reported as `unplaced`, a plain
///   amount for the bot to talk about ("Yetiştiğim kadar / Yeni tarih / Bırak"), never a "behind" state.
public enum Planner {
    public struct Plan: Hashable, Sendable {
        /// Only days with a share (> 0).
        public var shares: [Day: Double]
        public var unplaced: Double
        public var total: Double { shares.values.reduce(0, +) }
    }

    public static func plan(remaining: Double, granule: Double, window: [Day],
                            capacity: [Day: Double], existing: [Day: Double] = [:]) -> Plan {
        let days = Array(Set(window)).sorted()
        let want = max(0, Int((remaining / granule).rounded()))
        let cap = Dictionary(uniqueKeysWithValues: days.map { ($0, max(0, Int(((capacity[$0] ?? 0) / granule + 1e-9).rounded(.down)))) })
        var units = Dictionary(uniqueKeysWithValues: days.map { ($0, min(cap[$0]!, Int(((existing[$0] ?? 0) / granule).rounded()))) })
        var sum = units.values.reduce(0, +)

        // Too much: take from the farthest day first.
        for day in days.reversed() where sum > want {
            let take = min(units[day]!, sum - want)
            units[day]! -= take
            sum -= take
        }
        // Too little: one granule at a time to the lightest day that has room.
        while sum < want, let day = days.filter({ units[$0]! < cap[$0]! }).min(by: { (units[$0]!, $0) < (units[$1]!, $1) }) {
            units[day]! += 1
            sum += 1
        }
        let shares = units.filter { $0.value > 0 }.mapValues { Double($0) * granule }
        return Plan(shares: shares, unplaced: Double(want - sum) * granule)
    }
}
