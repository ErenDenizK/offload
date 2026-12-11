import SwiftUI
import OffloadCore

/// How a row or piece joins its neighbours in a run of things said in order (§93, variant a: stacked, hairline gap).
/// The corners that touch lose their roundness; nothing else is drawn (no line, no arrow, no "after" text).
/// Only made while the relations flag is on (`AppModel.relationsFlag`); with it off every row joins nothing.
struct RowJoin: Sendable, Equatable {
    var above = false
    var below = false
    var earlierElsewhere = false
    var laterElsewhere = false
    /// The title of the open thing it comes after, for VoiceOver (the corners are the only visible cue).
    var after: String? = nil

    /// Variant a's two numbers, from the sketch (sketches/relations, "Kurallar"). Local until they are tokens
    /// (lead, 2026-12-11: local constants for now).
    static let joinedRadius: Double = 5
    static let gap: CGFloat = 2

    init(above: Bool = false, below: Bool = false, earlierElsewhere: Bool = false, laterElsewhere: Bool = false, after: String? = nil) {
        self.above = above; self.below = below; self.earlierElsewhere = earlierElsewhere; self.laterElsewhere = laterElsewhere; self.after = after
    }

    init?(_ r: Order.Row, in state: OffloadState) {
        guard r.joinsAbove || r.joinsBelow || r.earlierElsewhere || r.laterElsewhere else { return nil }
        self.init(above: r.joinsAbove, below: r.joinsBelow, earlierElsewhere: r.earlierElsewhere, laterElsewhere: r.laterElsewhere,
                  after: Order.earlier(of: r.thing, in: state)?.title)
    }

    /// The plate's corners with the touching ones at the joined radius (leading = left: the app is left to right).
    func corners(_ c: Corners) -> Corners {
        let r = Self.joinedRadius
        return Corners(above || earlierElsewhere ? min(r, c.topLeft) : c.topLeft,
                       above ? min(r, c.topRight) : c.topRight,
                       below ? min(r, c.bottomRight) : c.bottomRight,
                       below || laterElsewhere ? min(r, c.bottomLeft) : c.bottomLeft)
    }

    /// The four flags for the UI tests ("order=above,below"), and the words VoiceOver reads.
    var code: String {
        "order=" + [(above, "above"), (below, "below"), (earlierElsewhere, "earlier"), (laterElsewhere, "later")]
            .filter(\.0).map(\.1).joined(separator: ",")
    }
    var spoken: String? { after.map { String(localized: "row.a11y.after \($0)") } }
}

extension Surface {
    /// This surface with a run's touching corners (nil join: unchanged).
    func joined(_ j: RowJoin?) -> Surface {
        guard let j else { return self }
        var s = self
        s.corners = j.corners(corners ?? .square)
        return s
    }
}

extension HomeData {
    /// One list as he sees it, with every run brought together (`Order.rows`), and each row's join.
    static func ordered(_ things: [Thing], in state: OffloadState) -> [(thing: Thing, join: RowJoin?)] {
        Order.rows(things, in: state).map { ($0.thing, RowJoin($0, in: state)) }
    }

    /// A stack's things (a group, the waiting stack, a later day) in their run order, with joins by id.
    static func stack(_ things: [Thing], in state: OffloadState, relations: Bool) -> (things: [Thing], joins: [String: RowJoin]) {
        guard relations else { return (things, [:]) }
        let rows = ordered(things, in: state)
        var joins: [String: RowJoin] = [:]
        for r in rows { if let j = r.join { joins[r.thing.id.rawValue] = j } }
        return (rows.map(\.thing), joins)
    }

    /// Today's plain rows and the picks as one list for the runs' sake (handoff §3.3): a row that joins the one above
    /// is drawn in the block of its run's first row, wherever that row is drawn. Rows that join nothing stay put.
    static func joinToday(_ today: [(Thing, RowModel)], _ picks: [(Thing, RowModel)], in state: OffloadState) -> (today: [RowModel], picks: [RowModel]) {
        let all = today.map { ($0.0, $0.1, false) } + picks.map { ($0.0, $0.1, true) }
        let byID = Dictionary(all.map { ($0.0.id, ($0.1, $0.2)) }, uniquingKeysWith: { a, _ in a })
        var t: [RowModel] = [], p: [RowModel] = [], inPicks = false
        for r in ordered(all.map(\.0), in: state) {
            guard let (row, picked) = byID[r.thing.id] else { continue }
            if r.join?.above != true { inPicks = picked }
            var row2 = row
            row2.join = r.join
            if inPicks { p.append(row2) } else { t.append(row2) }
        }
        return (t, p)
    }
}
