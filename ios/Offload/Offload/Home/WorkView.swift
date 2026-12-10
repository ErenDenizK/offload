import SwiftUI

/// A work with today's share, closed (design_spec §5.7): the backing (title, day band, leaf) behind, today's share
/// in front as a row, overlapping the backing.
struct WorkView: View {
    @Environment(\.world) private var world
    let work: PinnedWork
    var shareSkin: Double = 1
    var open = false
    var onBack: () -> Void = {}
    var onShare: () -> Void = {}
    /// The open backing's natural height (measured on a hidden open form) and the work's width.
    @State private var openHeight: CGFloat?
    @State private var width: CGFloat?
    @State private var origin = OriginBox()
    /// Where each day sits in the closed band and in the open columns (measured on the two forms, unseen), by the
    /// column it becomes (WorkBand.columnID): each day is one plate that morphs between the two.
    @State private var bandAt: [String: CGRect] = [:]
    @State private var columnAt: [String: CGRect] = [:]
    /// The title, hour and leaf are drawn once and moved (movingParts); the backing, the days and the share are
    /// explicit morphs on the same spring (WorkFrame).

    var body: some View {
        let S = Tokens.Surfaces.self, a = world.marks[work.area]
        let w = workWidth
        WorkFrame(view: self, progress: open ? 1 : 0, openHeight: openHeight ?? S.workBack.size[1].pt, width: w,
                  bandAt: bandAt, columnAt: columnAt)
            .background(alignment: .topLeading) {
                // The two forms, unseen: the height the backing grows to and the places of the days.
                ZStack(alignment: .topLeading) {
                    openBack(a, matched: false, measure: true)
                        .fixedSize(horizontal: false, vertical: true)
                        .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { openHeight = $0 }
                        .onPreferenceChange(WorkPieceKey.self) { v in MainActor.assumeIsolated { columnAt = v } }
                    closedBack(a, S.workBack, matched: false, measure: true)
                        .offset(x: WorkFrame.closedInset)
                        .onPreferenceChange(WorkPieceKey.self) { v in MainActor.assumeIsolated { bandAt = v } }
                }
                .hidden()
                .accessibilityHidden(true)
            }
            .coordinateSpace(.named(WorkPieceKey.space))
            // The width the home offers (every row's), not the work's own frame: measuring the frame it sets locked
            // the work at the design width, so on a wider phone its share was narrower than every other row.
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { width = $0 }
            .motionOrigin(origin)
    }

    /// The day plates: each segment of the band morphs into its column (frame, corners, colour on q); the earlier done
    /// days fold into column 0 and fade on the way, a column no segment becomes fades in.
    fileprivate struct Day: Identifiable {
        let id: String
        let from: MorphLook
        let to: MorphLook
        let fade: Int   // −1 fades out, +1 fades in, 0 stays
    }

    fileprivate func days(_ bandAt: [String: CGRect], _ columnAt: [String: CGRect]) -> [Day] {
        let S = Tokens.Surfaces.self, a = world.marks[work.area]
        func seg(_ k: PinnedWork.Kind) -> Surface { k == .done ? S.workDayDone : k == .today ? S.workDayToday : S.workDayLater }
        func col(_ k: PinnedWork.Kind) -> Surface { k == .done ? S.workOpenDayDone : k == .today ? S.workOpenDayToday : S.workOpenDayLater }
        var out: [Day] = [], covered: Set<String> = []
        for (k, s) in work.segments.enumerated() {
            let id = WorkBand.columnID(k, work.segments), target = id.hasPrefix("d") ? "c0" : id
            guard let f = bandAt[id], let t = columnAt[target], let ci = Int(target.dropFirst()), ci < work.columns.count else { continue }
            covered.insert(target)
            out.append(Day(id: id, from: MorphLook(rect: f, surface: seg(s.kind), area: a),
                           to: MorphLook(rect: t, surface: col(work.columns[ci].kind), area: a), fade: id.hasPrefix("d") ? -1 : 0))
        }
        for (i, c) in work.columns.enumerated() where !covered.contains("c\(i)") {
            guard let t = columnAt["c\(i)"] else { continue }
            out.append(Day(id: "c\(i)", from: MorphLook(rect: t, surface: col(c.kind), area: a), to: MorphLook(rect: t, surface: col(c.kind), area: a), fade: 1))
        }
        return out
    }

    /// The share's height: its row form's.
    fileprivate var shareHeight: CGFloat {
        let S = Tokens.Surfaces.self
        return (work.share.form == .done || work.share.form == .dropped ? S.done : S.row).size[1].pt
    }

    fileprivate func parts(_ open: Bool) -> some View {
        let a = world.marks[work.area]
        return Group { if open { openBack(a, matched: true) } else { closedBack(a, Tokens.Surfaces.workBack, matched: true) } }
    }

    fileprivate var originBox: OriginBox { origin }

    /// D59 #12: the title, the hour and the leaf are one element each, drawn once and moved on the toggle's spring
    /// from their closed place to their open one (q), the title's colour going with it. Swapping two copies by
    /// matched geometry cross-faded them, so mid-way the texts dimmed and the leaf showed as a dark square.
    @ViewBuilder fileprivate func movingParts(_ q: Double) -> some View {
        let S = Tokens.Surfaces.self, a = world.marks[work.area]
        let place = { (k: String) -> CGRect? in
            guard let c = bandAt[k], let o = columnAt[k] else { return nil }
            return Morph.lerp(c, o, q)
        }
        if let r = place("title") {
            Text(verbatim: work.title).modifier(TextRoleModifier(role: Tokens.Text.workTitle))
                .foregroundStyle(Morph.lerp(world.resolve(S.workTitle.text!, area: a), world.resolve(S.workOpenTitle.text!, area: a), q).color)
                .lineLimit(1).fixedSize()
                .frame(width: r.width, height: r.height, alignment: .topLeading)
                .offset(x: r.minX, y: r.minY).allowsHitTesting(false)
        }
        if let r = place("due") {
            Text(verbatim: work.due).modifier(TextRoleModifier(role: Tokens.Text.dueHour))
                .foregroundStyle(world.resolve(S.leafHour.text!, area: a).color)
                .lineLimit(1).fixedSize()
                .frame(width: r.width, height: r.height, alignment: .topLeading)
                .offset(x: r.minX, y: r.minY).allowsHitTesting(false)
        }
        if let l = work.leaf, let r = place("leaf") {
            LeafView(area: work.area, weekday: l.weekday, day: l.day, small: true)
                .frame(width: r.width, height: r.height, alignment: .topLeading)
                .offset(x: r.minX, y: r.minY).allowsHitTesting(false)
        }
    }
    /// The work's width (the home's row width) and its closed backing's: inset `closedInset` on each side.
    fileprivate var workWidth: CGFloat { width ?? Tokens.Surfaces.workBack.size[0].pt + 2 * WorkFrame.closedInset }
    fileprivate var closedWidth: CGFloat { workWidth - 2 * WorkFrame.closedInset }

    /// The closed form. `measure`: the unseen copy that reports where the days sit; the drawn forms leave the day
    /// plates to WorkFrame (their places stay, empty).
    private func closedBack(_ a: RGBA, _ back: Surface, matched: Bool, measure: Bool = false) -> some View {
        let S = Tokens.Surfaces.self
        return HStack(alignment: .top, spacing: Tokens.Gap.Work.titleToLeaf) {
                VStack(alignment: .leading, spacing: Tokens.Gap.Work.titleToDays) {
                    Text(verbatim: work.title).modifier(TextRoleModifier(role: Tokens.Text.workTitle))
                        .foregroundStyle(world.resolve(S.workTitle.text!, area: a).color)
                        .workPart("title", drawn: matched, measure: measure)
                    WorkBand(work: work, measure: measure, drawn: false).frame(height: S.workDays.size[1].pt)
                }
                Text(verbatim: work.due).modifier(TextRoleModifier(role: Tokens.Text.dueHour))
                    .foregroundStyle(world.resolve(S.leafHour.text!, area: a).color)
                    .workPart("due", drawn: matched, measure: measure)
                if let l = work.leaf { LeafView(area: work.area, weekday: l.weekday, day: l.day, small: true).workPart("leaf", drawn: matched, measure: measure) }
            }
            .padding(EdgeInsets(top: back.padding[0], leading: back.padding[3], bottom: back.padding[2], trailing: back.padding[1]))
            .frame(width: closedWidth, height: back.size[1].pt, alignment: .topLeading)
    }

    static var labelRow: CGFloat { Tokens.Surfaces.workOpenLabels.size[1].pt + Tokens.Surfaces.workOpenLabels.gap }

    /// Open (design_spec §5.7): full width, r 20 20 8 8, columns 6 + 16 × share-of-largest tall, labels under them.
    private func openBack(_ a: RGBA, matched: Bool, measure: Bool = false) -> some View {
        let S = Tokens.Surfaces.self, back = S.workOpenBack
        let largest = work.columns.map(\.amount).max() ?? 1
        let lo = S.workDays.size[1].pt, hi = S.workOpenDays.size[1].pt
        return VStack(alignment: .leading, spacing: Tokens.Gap.Work.titleToDays) {
            HStack(alignment: .top, spacing: Tokens.Gap.Work.titleToLeaf) {
                Text(verbatim: work.title).modifier(TextRoleModifier(role: Tokens.Text.workTitle))
                    .foregroundStyle(world.resolve(S.workOpenTitle.text!, area: a).color)
                    .workPart("title", drawn: matched, measure: measure)
                Spacer(minLength: 0)
                Text(verbatim: work.due).modifier(TextRoleModifier(role: Tokens.Text.dueHour))
                    .foregroundStyle(world.resolve(S.leafHour.text!, area: a).color)
                    .workPart("due", drawn: matched, measure: measure)
                if let l = work.leaf { LeafView(area: work.area, weekday: l.weekday, day: l.day, small: true).workPart("leaf", drawn: matched, measure: measure) }
            }
            GeometryReader { geo in
                let gaps = S.workOpenDays.gap * CGFloat(max(0, work.columns.count - 1))
                HStack(alignment: .bottom, spacing: S.workOpenDays.gap) {
                    ForEach(Array(work.columns.enumerated()), id: \.offset) { i, c in
                        let surface = c.kind == .done ? S.workOpenDayDone : c.kind == .today ? S.workOpenDayToday : S.workOpenDayLater
                        // Columns share the width; only their height follows the hours.
                        let w = (geo.size.width - gaps) / CGFloat(max(1, work.columns.count))
                        VStack(spacing: S.workOpenLabels.gap) {
                            Spacer(minLength: 0)
                            // The column's plate is drawn by WorkFrame (one plate per day across both forms).
                            Plate(surface: surface, area: a).frame(width: w, height: lo + (hi - lo) * CGFloat(c.amount / largest))
                                .opacity(0)
                                .workPiece(measure ? "c\(i)" : nil)
                            // The word regular, the number in the title weight (the golden's "önce 6").
                            let num = Tokens.TextRole(size: Tokens.Text.workLabels.size, cssWeight: Tokens.Text.rowTitle.cssWeight,
                                                      lineHeight: Tokens.Text.workLabels.lineHeight, tracking: Tokens.Text.workLabels.tracking)
                            (Text(verbatim: c.label + " ") + Text(verbatim: Words.number(c.amount)).font(Font(num.uiFont)))
                            .modifier(TextRoleModifier(role: Tokens.Text.workLabels))
                            .foregroundStyle(world.resolve((c.kind == .today ? S.workOpenLabelToday : S.workOpenLabel).text!, area: a).color)
                            .lineLimit(1).minimumScaleFactor(0.8)
                            .frame(width: w)
                        }
                    }
                }
            }
            .frame(height: hi + S.workOpenLabels.size[1].pt + S.workOpenLabels.gap)
        }
        .padding(EdgeInsets(top: back.padding[0], leading: back.padding[3], bottom: back.padding[2], trailing: back.padding[1]))
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

}

/// The work at progress q between closed (0) and open (1), on the toggle's `stack` spring frame by frame (recorded
/// work.open / work.close): the backing is one plate whose frame (inset 10 → full width, 59 → the open height),
/// corners (18 18 0 0 → 20 20 8 8) and colour morph by q; the share rides its bottom edge (overlap 14 → gap 3) and its
/// top corners go 18 → 8 on the same q (row → shareAttached); the rows below follow the live height.
private struct WorkFrame: View, @preconcurrency Animatable {
    @Environment(\.world) private var world
    let view: WorkView
    var progress: Double
    let openHeight: CGFloat
    let width: CGFloat
    let bandAt: [String: CGRect]
    let columnAt: [String: CGRect]
    var animatableData: Double { get { progress } set { progress = newValue } }

    /// The closed backing's inset from each side (its width is the token's; open, it spans the work).
    static var closedInset: CGFloat { (Tokens.Layout.frame.width - 2 * Tokens.Space.gutter - Tokens.Surfaces.workBack.size[0].pt) / 2 }

    var body: some View {
        let S = Tokens.Surfaces.self, G = Tokens.Gap.Work.self, q = progress, w = width, a = world.marks[view.work.area]
        let closedW = view.closedWidth, closedH = S.workBack.size[1].pt
        let back = Morph.lerp(CGRect(x: (w - closedW) / 2, y: 0, width: closedW, height: closedH),
                              CGRect(x: 0, y: 0, width: w, height: openHeight), q)
        let shareTop = Morph.lerp(closedH + G.backToShare, openHeight + G.openBackToShare, q)
        let backSurface = Surface.morph(S.workBack, a, S.workOpenBack, a, q, in: world)
        let shareFrom = RowView.plate(view.work.share.form)
        let shareCorners = Morph.lerp(shareFrom.corners ?? .square, S.shareAttached.corners ?? .square, q)
        let o = view.originBox.p, id = view.work.id
        let _ = MainActor.assumeIsolated {
            MotionProbe.shared.log("[data-k=\"pin:\(id)\"]", CGRect(x: o.x, y: o.y, width: w, height: shareTop + view.shareHeight))
            MotionProbe.shared.log("[data-k=\"pin:\(id)#b\"]", back.offsetBy(dx: o.x, dy: o.y), corners: backSurface.corners)
            MotionProbe.shared.log("rect:" + view.work.share.id, CGRect(x: o.x, y: o.y + shareTop, width: w, height: view.shareHeight), corners: shareCorners)
        }
        ZStack(alignment: .topLeading) {
            Plate(surface: backSurface, area: a)
                .frame(width: max(0, back.width), height: max(0, back.height))
                .offset(x: back.minX, y: back.minY)
            ForEach(view.days(bandAt, columnAt)) { d in
                MorphPlate(from: d.from, to: d.to, progress: q, probe: "[data-k=\"pin:\(id)#\(d.id)\"]", probeOrigin: o)
                    .opacity(d.fade < 0 ? Morph.fadeOut(q) : d.fade > 0 ? Morph.fadeIn(q) : 1)
            }
            view.parts(view.open)
                .frame(width: view.open ? w : closedW, alignment: .topLeading)
                .contentShape(Rectangle()).pressTap(view.onBack)
                // §87: one VoiceOver stop for the work ("Dönem projesi, 6 gün"); the drawn texts below are its picture.
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: view.work.title + ", " + view.work.due))
                .accessibilityAddTraits(.isButton)
                .offset(x: view.open ? 0 : (w - closedW) / 2)
            Group { view.movingParts(q) }.accessibilityHidden(true)
            RowView(row: view.work.share, plated: false)
                .background(MorphSkin(from: shareFrom, to: S.shareAttached, area: a, progress: q))
                .popSource(view.work.share.id)
                .pressTap(view.onShare)
                .opacity(view.shareSkin)
                .offset(y: shareTop)
        }
        .frame(width: w, height: max(0, shareTop + view.shareHeight), alignment: .topLeading)
    }
}

private extension View {
    /// The title, hour and leaf in a form: in the hidden measuring copies they report their place (WorkFrame draws
    /// each once, moving between its closed and open places); in the drawn forms they only keep their room.
    @ViewBuilder func workPart(_ key: String, drawn: Bool, measure: Bool) -> some View {
        if measure { workPiece(key) } else if drawn { opacity(0) } else { self }
    }
}

/// The work's days as one band: a segment per day, widths by amount, done / today / later (design_spec §5.7).
struct WorkBand: View {
    @Environment(\.world) private var world
    let work: PinnedWork
    /// Reports each segment's place by the column it becomes (WorkView measures the closed form with it).
    var measure = false
    /// False where the work draws the day plates itself (WorkFrame); the pop's band draws them here.
    var drawn = true

    /// The open column a segment becomes: the earlier days fold into column 0 (the last done segment carries it),
    /// today and each later day keep their own; the other done segments fade.
    static func columnID(_ k: Int, _ segments: [(kind: PinnedWork.Kind, amount: Double)]) -> String {
        let done = segments.filter { $0.kind == .done }.count
        if segments[k].kind == .done { return k == done - 1 ? "c0" : "d\(k)" }
        return "c\(k - done + (done > 0 ? 1 : 0))"
    }

    var body: some View {
        let S = Tokens.Surfaces.self, a = world.marks[work.area]
        GeometryReader { geo in
            let total = work.segments.reduce(0) { $0 + $1.amount }
            let gaps = Tokens.Gap.Work.dayToDay * CGFloat(max(0, work.segments.count - 1))
            HStack(spacing: Tokens.Gap.Work.dayToDay) {
                ForEach(Array(work.segments.enumerated()), id: \.offset) { k, s in
                    let surface = s.kind == .done ? S.workDayDone : s.kind == .today ? S.workDayToday : S.workDayLater
                    Plate(surface: surface, area: a)
                        .frame(width: total > 0 ? (geo.size.width - gaps) * CGFloat(s.amount / total) : 0)
                        .opacity(drawn ? 1 : 0)
                        .workPiece(measure ? WorkBand.columnID(k, work.segments) : nil)
                }
            }
        }
    }
}

/// The work's day places by column id, in the work's own space.
struct WorkPieceKey: PreferenceKey {
    static let space = "work"
    static let defaultValue: [String: CGRect] = [:]
    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) { value.merge(nextValue()) { $1 } }
}

private extension View {
    @ViewBuilder func workPiece(_ key: String?) -> some View {
        if let key { background(GeometryReader { g in Color.clear.preference(key: WorkPieceKey.self, value: [key: g.frame(in: .named(WorkPieceKey.space))]) }) }
        else { self }
    }
}
