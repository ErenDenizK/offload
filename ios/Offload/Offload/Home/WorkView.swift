import SwiftUI

/// A work with today's share, closed (design_spec §5.7): the backing (title, day band, leaf) behind, today's share
/// in front as a row, overlapping the backing.
struct WorkView: View {
    let work: PinnedWork
    var shareSkin: Double = 1

    var body: some View {
        let S = Tokens.Surfaces.self, a = Tokens.areaColor(work.area)
        let back = S.workBack
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: Tokens.Gap.Work.titleToLeaf) {
                VStack(alignment: .leading, spacing: Tokens.Gap.Work.titleToDays) {
                    Text(verbatim: work.title).modifier(TextRoleModifier(role: Tokens.Text.workTitle))
                        .foregroundStyle(S.workTitle.text!.resolve(a).color)
                    WorkBand(work: work).frame(height: S.workDays.size[1].pt)
                }
                Text(verbatim: work.due).modifier(TextRoleModifier(role: Tokens.Text.dueHour))
                    .foregroundStyle(S.leafHour.text!.resolve(a).color)
                if let l = work.leaf { LeafView(area: work.area, weekday: l.weekday, day: l.day, small: true) }
            }
            .padding(EdgeInsets(top: back.padding[0], leading: back.padding[3], bottom: back.padding[2], trailing: back.padding[1]))
            .frame(width: back.size[0].pt, height: back.size[1].pt, alignment: .topLeading)
            .background(Plate(surface: back, area: a))
            RowView(row: work.share)
                .popSource(work.share.id)
                .opacity(shareSkin)
                .padding(.top, Tokens.Gap.Work.backToShare)
        }
    }
}

/// The work's days as one band: a segment per day, widths by amount, done / today / later (design_spec §5.7).
struct WorkBand: View {
    let work: PinnedWork
    var body: some View {
        let S = Tokens.Surfaces.self, a = Tokens.areaColor(work.area)
        GeometryReader { geo in
            let total = work.segments.reduce(0) { $0 + $1.amount }
            let gaps = Tokens.Gap.Work.dayToDay * CGFloat(max(0, work.segments.count - 1))
            HStack(spacing: Tokens.Gap.Work.dayToDay) {
                ForEach(Array(work.segments.enumerated()), id: \.offset) { _, s in
                    let surface = s.kind == .done ? S.workDayDone : s.kind == .today ? S.workDayToday : S.workDayLater
                    Plate(surface: surface, area: a)
                        .frame(width: total > 0 ? (geo.size.width - gaps) * CGFloat(s.amount / total) : 0)
                }
            }
        }
    }
}
