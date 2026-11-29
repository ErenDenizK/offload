import SwiftUI
import OffloadCore

/// The day line (design_spec §5.2). Closed: one line, bold time then name, entries joined by a middle dot; names drop
/// from the end first, then whole entries fold into "+k"; never an ellipsis. Open (a tap): one row per entry under
/// "Şimdi", the free stretch under a row, "sonrası boş" at the end; the height grows on `stack` and each row comes
/// down from the line in turn (recorded dayline.open / dayline.close).
struct DayLineView: View {
    let entries: [DayEntry]
    let day: Day
    var now: ClockTime? = nil
    var open = false
    var onTap: () -> Void = {}

    var body: some View {
        let S = Tokens.Surfaces.self, D = Tokens.DayLine.self
        ZStack(alignment: .topLeading) {
            closed
                .opacity(open ? 0 : 1)
                .animation(Tokens.Motion.animation(Tokens.Motion.quick), value: open)
            if open {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { i, r in
                        row(r)
                            .transition(.opacity.combined(with: .offset(y: -CGFloat(i) * D.row)))
                            .transaction { $0.animation = Tokens.Motion.animation(Tokens.Motion.stack).delay(Tokens.Motion.MenuStep.delay(i)) }
                    }
                }
                .padding(.top, D.firstY)
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(height: open ? openHeight : S.day.size[1].pt, alignment: .top)
        .clipped()
        .padding(.horizontal, Tokens.Space.gutter)
        .contentShape(Rectangle())
        .pressTap(scale: 1, onTap)
        .animation(Tokens.Motion.animation(Tokens.Motion.stack), value: open)
    }

    // MARK: Closed

    private var closed: some View {
        ViewThatFits(in: .horizontal) {
            ForEach((0...entries.count).reversed(), id: \.self) { shown in line(shown: shown) }
        }
        .frame(maxWidth: .infinity, minHeight: Tokens.Surfaces.day.size[1].pt, maxHeight: Tokens.Surfaces.day.size[1].pt, alignment: .leading)
    }

    private func line(shown: Int) -> some View {
        let T = Tokens.Text.self, S = Tokens.Surfaces.self, a = Tokens.Palette.fg
        return HStack(spacing: 0) {
            ForEach(Array(entries.prefix(shown).enumerated()), id: \.offset) { i, e in
                if i > 0 {
                    Text(verbatim: "·").modifier(TextRoleModifier(role: T.dayline))
                        .foregroundStyle(S.daySep.text!.resolve(a).color)
                        .frame(width: Tokens.DayLine.sepWidth)
                }
                Text(verbatim: Words.time(e.start, on: day)).modifier(TextRoleModifier(role: T.daylineTime))
                    .foregroundStyle(Tokens.Palette.fg.color)
                Text(verbatim: e.title).modifier(TextRoleModifier(role: T.daylineName))
                    .foregroundStyle(S.dayName.text!.resolve(a).color)
                    .padding(.leading, Tokens.DayLine.nameGap)
            }
            if shown < entries.count {
                Text(verbatim: "+\(entries.count - shown)").modifier(TextRoleModifier(role: T.daylineName))
                    .foregroundStyle(S.daySep.text!.resolve(a).color)
                    .padding(.leading, Tokens.DayLine.nameGap)
            }
        }
        .lineLimit(1)
        .fixedSize()
    }

    // MARK: Open

    struct OpenRow { var time: ClockTime; var title: String; var length: Int?; var free: Int?; var end = false }

    /// Şimdi, each entry with its length and the free stretch after it, then "sonrası boş".
    private var rows: [OpenRow] {
        let minGap = DaySettings().minGapMinutes
        let nowMin = now.map { $0.hour * 60 + $0.minute }
        func free(_ from: Int, _ to: Int?) -> Int? { to.map { $0 - from }.flatMap { $0 >= minGap ? $0 : nil } }
        var out: [OpenRow] = []
        if let n = now, let nm = nowMin {
            out.append(OpenRow(time: n, title: String(localized: "dayline.now"), length: nil, free: free(nm, entries.first.map { $0.start.hour * 60 + $0.start.minute })))
        }
        for (i, e) in entries.enumerated() {
            let next = i + 1 < entries.count ? entries[i + 1].start.hour * 60 + entries[i + 1].start.minute : nil
            out.append(OpenRow(time: e.start, title: e.title, length: e.end - (e.start.hour * 60 + e.start.minute), free: free(e.end, next)))
        }
        if let last = entries.last, let t = ClockTime(hour: min(23, last.end / 60), minute: last.end % 60) {
            out.append(OpenRow(time: t, title: String(localized: "dayline.after"), length: nil, free: nil, end: true))
        }
        return out
    }

    private var openHeight: CGFloat {
        let D = Tokens.DayLine.self
        // The host is the last row's top + tailPad (core.js mountDay: host = rows + 22).
        return D.firstY + rows.dropLast().map { D.row + ($0.free != nil ? D.gapRow : 0) }.reduce(0, +) + D.tailPad
    }

    private func row(_ r: OpenRow) -> some View {
        let T = Tokens.Text.self, S = Tokens.Surfaces.self, D = Tokens.DayLine.self, a = Tokens.Palette.fg
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                Text(verbatim: Words.time(r.time, on: day)).modifier(TextRoleModifier(role: T.daylineTime))
                    .foregroundStyle(Tokens.Palette.fg.color)
                    .frame(width: D.nameX, alignment: .leading)
                Text(verbatim: r.title).modifier(TextRoleModifier(role: T.daylineName))
                    .foregroundStyle((r.end ? S.dayEnd : S.dayName).text!.resolve(a).color)
                if let l = r.length {
                    Text(verbatim: Words.length(minutes: l)).modifier(TextRoleModifier(role: T.daylineName))
                        .foregroundStyle(S.dayLength.text!.resolve(a).color)
                        .padding(.leading, D.lengthGap)
                }
            }
            .frame(height: T.daylineTime.lineHeight ?? T.daylineTime.size, alignment: .leading)
            if let f = r.free {
                Text(verbatim: String(localized: "dayline.free \(Words.length(minutes: f, short: true, whole: true))"))
                    .modifier(TextRoleModifier(role: T.daylineFree))
                    .foregroundStyle(S.dayFree.text!.resolve(a).color)
                    .padding(.leading, D.nameX)
                    .frame(height: D.gapRow, alignment: .topLeading)
            }
        }
        .frame(height: D.row + (r.free != nil ? D.gapRow : 0), alignment: .topLeading)
    }
}
