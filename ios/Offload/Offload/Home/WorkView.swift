import SwiftUI

/// A work with today's share, closed (design_spec §5.7): the backing (title, day band, leaf) behind, today's share
/// in front as a row, overlapping the backing.
struct WorkView: View {
    let work: PinnedWork
    var shareSkin: Double = 1
    var open = false
    var onBack: () -> Void = {}
    var onShare: () -> Void = {}
    /// The content's natural height; the frame follows it on `stack` frame by frame (rows below follow).
    @State private var natural: CGFloat?
    /// Whether the last measurement was of the open form (the instant part belongs to the measurement, not the tap).
    @State private var measuredOpen = false
    /// One element per part across the two forms: the band's segments become the columns, the title, hour, leaf and
    /// the backing plate move to their open places (the recorded work.open / work.close on `stack`).
    @Namespace private var morph

    var body: some View {
        let S = Tokens.Surfaces.self, a = Tokens.areaColor(work.area)
        let back = S.workBack
        VStack(spacing: 0) {
            // One backing for both forms (state → style): its corners and its colour (workBack → workOpenBack) morph
            // on `stack` together with the frame, both ways; the parts move over it by matched geometry.
            Group { if open { openBack(a) } else { closedBack(a, back) } }
                .background(alignment: .topLeading) {
                    WorkBacking(area: a, progress: open ? 1 : 0)   // animates in the toggle's own stack transaction
                }
                .contentShape(Rectangle()).pressTap(onBack)
            RowView(row: work.share, platedWith: open ? S.shareAttached : nil)
                .popSource(work.share.id)
                .pressTap(onShare)
                .opacity(shareSkin)
                .padding(.top, open ? Tokens.Gap.Work.openBackToShare : Tokens.Gap.Work.backToShare)
        }
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self, of: { $0.size.height }) { natural = $0; measuredOpen = open }
        .frame(maxHeight: .infinity, alignment: .top)
        // The label row's space comes and goes at once (the recording's first-frame step); the rest springs.
        .modifier(AnimatedHeight(height: (natural ?? S.work.size[1].pt) - (measuredOpen ? WorkView.labelRow : 0),
                                 key: "[data-k=\"pin:\(work.id)\"]", instant: measuredOpen ? WorkView.labelRow : 0))
        .animation(Anim.spring(Tokens.Motion.stack), value: natural)
    }

    private func closedBack(_ a: RGBA, _ back: Surface) -> some View {
        let S = Tokens.Surfaces.self
        return HStack(alignment: .top, spacing: Tokens.Gap.Work.titleToLeaf) {
                VStack(alignment: .leading, spacing: Tokens.Gap.Work.titleToDays) {
                    Text(verbatim: work.title).modifier(TextRoleModifier(role: Tokens.Text.workTitle))
                        .foregroundStyle(S.workTitle.text!.resolve(a).color)
                        .matchedGeometryEffect(id: "title", in: morph)
                    WorkBand(work: work, morph: morph).frame(height: S.workDays.size[1].pt)
                }
                Text(verbatim: work.due).modifier(TextRoleModifier(role: Tokens.Text.dueHour))
                    .foregroundStyle(S.leafHour.text!.resolve(a).color)
                    .matchedGeometryEffect(id: "due", in: morph)
                if let l = work.leaf { LeafView(area: work.area, weekday: l.weekday, day: l.day, small: true).matchedGeometryEffect(id: "leaf", in: morph) }
            }
            .padding(EdgeInsets(top: back.padding[0], leading: back.padding[3], bottom: back.padding[2], trailing: back.padding[1]))
            .frame(width: back.size[0].pt, height: back.size[1].pt, alignment: .topLeading)
    }

    static var labelRow: CGFloat { Tokens.Surfaces.workOpenLabels.size[1].pt + Tokens.Surfaces.workOpenLabels.gap }

    /// Open (design_spec §5.7): full width, r 20 20 8 8, columns 6 + 16 × share-of-largest tall, labels under them.
    private func openBack(_ a: RGBA) -> some View {
        let S = Tokens.Surfaces.self, back = S.workOpenBack
        let largest = work.columns.map(\.amount).max() ?? 1
        let lo = S.workDays.size[1].pt, hi = S.workOpenDays.size[1].pt
        return VStack(alignment: .leading, spacing: Tokens.Gap.Work.titleToDays) {
            HStack(alignment: .top, spacing: Tokens.Gap.Work.titleToLeaf) {
                Text(verbatim: work.title).modifier(TextRoleModifier(role: Tokens.Text.workTitle))
                    .foregroundStyle(S.workOpenTitle.text!.resolve(a).color)
                    .matchedGeometryEffect(id: "title", in: morph)
                Spacer(minLength: 0)
                Text(verbatim: work.due).modifier(TextRoleModifier(role: Tokens.Text.dueHour))
                    .foregroundStyle(S.leafHour.text!.resolve(a).color)
                    .matchedGeometryEffect(id: "due", in: morph)
                if let l = work.leaf { LeafView(area: work.area, weekday: l.weekday, day: l.day, small: true).matchedGeometryEffect(id: "leaf", in: morph) }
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
                            Plate(surface: surface, area: a).frame(width: w, height: lo + (hi - lo) * CGFloat(c.amount / largest))
                                .matchedGeometryEffect(id: "c\(i)", in: morph)
                            // The word regular, the number in the title weight (the golden's "önce 6").
                            let num = Tokens.TextRole(size: Tokens.Text.workLabels.size, cssWeight: Tokens.Text.rowTitle.cssWeight,
                                                      lineHeight: Tokens.Text.workLabels.lineHeight, tracking: Tokens.Text.workLabels.tracking)
                            (Text(verbatim: c.label + " ") + Text(verbatim: Words.number(c.amount)).font(Font(num.uiFont)))
                            .modifier(TextRoleModifier(role: Tokens.Text.workLabels))
                            .foregroundStyle((c.kind == .today ? S.workOpenLabelToday : S.workOpenLabel).text!.resolve(a).color)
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

/// The work's backing, closed (workBack) → open (workOpenBack) by `progress`: corners interpolated, the two surfaces'
/// colours cross-faded on the same shape, so the plate is one element that changes in step with the morph.
struct WorkBacking: View, @preconcurrency Animatable {
    var area: RGBA
    var progress: Double
    var animatableData: Double { get { progress } set { progress = newValue } }

    var body: some View {
        let S = Tokens.Surfaces.self, p = max(0, min(1, progress))
        let a = S.workBack.corners ?? Corners(0, 0, 0, 0), b = S.workOpenBack.corners ?? a
        let l = { (x: Double, y: Double) in x + (y - x) * p }
        let c = Corners(l(a.topLeft, b.topLeft), l(a.topRight, b.topRight), l(a.bottomRight, b.bottomRight), l(a.bottomLeft, b.bottomLeft))
        var closed = S.workBack, opened = S.workOpenBack
        closed.corners = c; opened.corners = c
        return ZStack {
            Plate(surface: closed, area: area).opacity(1 - p)
            Plate(surface: opened, area: area).opacity(p)
        }
    }
}

/// The work's days as one band: a segment per day, widths by amount, done / today / later (design_spec §5.7).
struct WorkBand: View {
    let work: PinnedWork
    var morph: Namespace.ID? = nil

    /// The open column a segment becomes: the earlier days fold into column 0 (the last done segment carries it),
    /// today and each later day keep their own; the other done segments fade.
    static func columnID(_ k: Int, _ segments: [(kind: PinnedWork.Kind, amount: Double)]) -> String {
        let done = segments.filter { $0.kind == .done }.count
        if segments[k].kind == .done { return k == done - 1 ? "c0" : "d\(k)" }
        return "c\(k - done + (done > 0 ? 1 : 0))"
    }

    var body: some View {
        let S = Tokens.Surfaces.self, a = Tokens.areaColor(work.area)
        GeometryReader { geo in
            let total = work.segments.reduce(0) { $0 + $1.amount }
            let gaps = Tokens.Gap.Work.dayToDay * CGFloat(max(0, work.segments.count - 1))
            HStack(spacing: Tokens.Gap.Work.dayToDay) {
                ForEach(Array(work.segments.enumerated()), id: \.offset) { k, s in
                    let surface = s.kind == .done ? S.workDayDone : s.kind == .today ? S.workDayToday : S.workDayLater
                    let plate = Plate(surface: surface, area: a)
                        .frame(width: total > 0 ? (geo.size.width - gaps) * CGFloat(s.amount / total) : 0)
                    if let morph { plate.matchedGeometryEffect(id: WorkBand.columnID(k, work.segments), in: morph) } else { plate }
                }
            }
        }
    }
}
