import SwiftUI
import OffloadCore

/// The day line, closed (design_spec §5.2): one line, bold time then name, entries joined by a middle dot.
/// Names drop from the end first, then whole entries fold into "+k"; never an ellipsis.
struct DayLineView: View {
    let entries: [DayEntry]
    let day: Day

    var body: some View {
        let T = Tokens.Text.self, S = Tokens.Surfaces.self, a = Tokens.Palette.fg
        ViewThatFits(in: .horizontal) {
            ForEach((0...entries.count).reversed(), id: \.self) { shown in
                line(shown: shown, names: true, T: T, S: S, a: a)
            }
        }
        .frame(maxWidth: .infinity, minHeight: S.day.size[1].pt, maxHeight: S.day.size[1].pt, alignment: .leading)
        .padding(.horizontal, Tokens.Space.gutter)
    }

    private func line(shown: Int, names: Bool, T: Tokens.Text.Type, S: Tokens.Surfaces.Type, a: RGBA) -> some View {
        HStack(spacing: 0) {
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
}
