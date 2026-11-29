import SwiftUI

/// The overview header (design_spec §5.1): an empty top room of 0.35 × the height (the light lives there), then the
/// date, the day sentence and the sub line. Its y never moves with the day's load.
struct HeaderView: View {
    let date: String
    let sentence: String
    let sub: String
    /// The height the top room is a share of (the Gallery canvas, or the safe height on a device).
    let height: CGFloat

    /// The header top room: a share of the height (Tokens.Layout.headerTopShare).
    static func topRoom(_ height: CGFloat) -> CGFloat {
        height * Tokens.Layout.headerTopShare
    }

    var body: some View {
        let T = Tokens.Text.self, S = Tokens.Surfaces.self
        VStack(alignment: .leading, spacing: 0) {
            Color.clear.frame(height: Self.topRoom(height))
            Text(verbatim: date)
                .modifier(TextRoleModifier(role: T.headerDate))
                .foregroundStyle(S.headerDate.text!.resolve(Tokens.Palette.fg3).color)
            Text(verbatim: sentence)
                .modifier(TextRoleModifier(role: T.headerSentence))
                .foregroundStyle(S.headerSentence.text!.resolve(Tokens.Palette.fg).color)
                .padding(.top, Tokens.Gap.Header.dateToSentence)
                .fixedSize(horizontal: false, vertical: true)
            Text(verbatim: sub)
                .modifier(TextRoleModifier(role: T.headerSub))
                .foregroundStyle(S.headerSub.text!.resolve(Tokens.Palette.fg2).color)
                .padding(.top, Tokens.Gap.Header.sentenceToSub)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Tokens.Space.gutter)
    }
}

