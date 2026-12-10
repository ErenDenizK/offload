/// Things said in order ("önce X, sonra Y"; decision log §57, §93). The only stored fact is `Thing.after`
/// on the later thing. Everything here reads it: closed and missing things in between are skipped, so a run
/// survives a middle that is done, dropped or gone, and a reopened thing is back in its place.
/// Order sets no day and holds nothing back: a later thing can be closed or moved at any time.
public enum Order {
    /// The open thing `t` comes after, if any.
    public static func earlier(of t: Thing, in state: OffloadState) -> Thing? {
        var seen: Set<ThingID> = [t.id]
        var next = t.after
        while let id = next, seen.insert(id).inserted, let e = state[id] {
            if e.state == .open { return e }
            next = e.after
        }
        return nil
    }

    /// The open things that come straight after `t`, in capture order. The reducer keeps this to one; a file
    /// from elsewhere, or a reopened thing, may give more.
    public static func later(of t: Thing, in state: OffloadState) -> [Thing] {
        state.things.filter { $0.after != nil && $0.state == .open && earlier(of: $0, in: state)?.id == t.id }
    }

    /// The last thing of the run that passes through `id`: where a new later thing goes.
    static func tail(of id: ThingID, in state: OffloadState) -> ThingID {
        var seen: Set<ThingID> = [id]
        var last = id
        while let t = state[last], let next = later(of: t, in: state).first, seen.insert(next.id).inserted { last = next.id }
        return last
    }

    /// A day, a time, a deadline or a measure of its own: the thing has a place without its run.
    public static func hasPlace(_ t: Thing) -> Bool { t.schedule != .none || t.deadline != nil || t.work != nil }

    /// An open thing with no place of its own is shown with its run: with the nearest thing before it that has
    /// a place, else the nearest after it. nil when it has a place, is in no run, or the whole run has none
    /// (then all of it waits together).
    public static func carrier(of t: Thing, in state: OffloadState) -> Thing? {
        guard t.state == .open, !hasPlace(t) else { return nil }
        var seen: Set<ThingID> = [t.id]
        var cur = t
        while let e = earlier(of: cur, in: state), seen.insert(e.id).inserted {
            if hasPlace(e) { return e }
            cur = e
        }
        cur = t
        while let l = later(of: cur, in: state).first, seen.insert(l.id).inserted {
            if hasPlace(l) { return l }
            cur = l
        }
        return nil
    }

    /// One row of a list, with how it joins its neighbours.
    public struct Row: Hashable, Sendable {
        public var thing: Thing
        /// The row above is of the same run: the corners that touch lose their roundness.
        public var joinsAbove = false
        public var joinsBelow = false
        /// The thing it comes after, or a thing that comes after it, is open but not in this list (another day).
        public var earlierElsewhere = false
        public var laterElsewhere = false
    }

    /// `things` (one list as he sees it) with every run brought together: a run sits where its first thing
    /// in the list sits, each later thing straight below the one it comes after. Things in no run keep their
    /// order and join nothing; so does a closed thing.
    public static func rows(_ things: [Thing], in state: OffloadState) -> [Row] {
        let listed = Set(things.map(\.id))
        var above: [ThingID: ThingID] = [:], elsewhereAbove: Set<ThingID> = [], elsewhereBelow: Set<ThingID> = []
        for t in state.things where t.state == .open && t.after != nil {
            guard let e = earlier(of: t, in: state) else { continue }
            if listed.contains(t.id), listed.contains(e.id) { above[t.id] = e.id }
            else if listed.contains(t.id) { elsewhereAbove.insert(t.id) }
            else if listed.contains(e.id) { elsewhereBelow.insert(e.id) }
        }
        var out: [Row] = []
        var placed: Set<ThingID> = []
        func place(_ t: Thing, joined: Bool) {
            guard placed.insert(t.id).inserted else { return }
            out.append(Row(thing: t, joinsAbove: joined, earlierElsewhere: elsewhereAbove.contains(t.id), laterElsewhere: elsewhereBelow.contains(t.id)))
            for l in things where above[l.id] == t.id { place(l, joined: true) }
        }
        for t in things where t.state != .open || above[t.id] == nil { place(t, joined: false) }
        // Only a loop (never stored by the reducer) leaves a thing unplaced: no row is ever lost.
        for t in things { place(t, joined: false) }
        for i in out.indices.dropLast() { out[i].joinsBelow = out[i + 1].joinsAbove }
        return out
    }

    /// Stored things with every `after` that cannot be read as order cleared: one that names no thing, the
    /// thing itself or a fixed entry, one on a fixed entry, and the link that would close a loop.
    static func cleaned(_ things: [Thing]) -> [Thing] {
        guard things.contains(where: { $0.after != nil }) else { return things }
        var out = things
        var byID = Dictionary(things.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        for i in out.indices {
            guard let a = out[i].after else { continue }
            var ok = out[i].kind == .thing && byID[a]?.kind == .thing
            var seen: Set<ThingID> = [out[i].id]
            var next: ThingID? = a
            while ok, let id = next {
                if !seen.insert(id).inserted { ok = false }
                next = byID[id]?.after
            }
            if !ok {
                out[i].after = nil
                byID[out[i].id] = out[i]
            }
        }
        return out
    }
}
