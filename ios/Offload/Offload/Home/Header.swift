import SwiftUI

/// The overview header (design_spec §5.1): an empty top room of 0.35 × the height (the light lives there), then the
/// date, the day sentence and the sub line. Its y never moves with the day's load.
struct HeaderView: View {
    let date: String
    let sentence: String
    let sub: String
    /// The height the top room is a share of (the Gallery canvas, or the safe height on a device).
    let height: CGFloat

    /// tokens.json frame: header top room = 0.35 H (Surfaces.headerTop height ÷ the 780 frame).
    static func topRoom(_ height: CGFloat) -> CGFloat {
        height * (Tokens.Surfaces.headerTop.size[1].pt / PrototypeFrame.size.height)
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
                .padding(.top, HomeSpace.dateToSentence)
                .fixedSize(horizontal: false, vertical: true)
            Text(verbatim: sub)
                .modifier(TextRoleModifier(role: T.headerSub))
                .foregroundStyle(S.headerSub.text!.resolve(Tokens.Palette.fg2).color)
                .padding(.top, HomeSpace.sentenceToSub)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Tokens.Space.gutter)
    }
}

/// The prototype's frame (tokens.json → frame: 390 × 780 pt). Not emitted to Tokens.swift yet (asked of the lead);
/// the one place it is written.
enum PrototypeFrame { static let size = CGSize(width: 390, height: 780) }

/// Gaps on the home that the tokens hold only as the space scale (component rects: date → sentence 10,
/// sentence → sub 8, sub → day line 12). Named here once so no view types a number.
enum HomeSpace {
    static let dateToSentence = Tokens.Space.scale[4]
    static let sentenceToSub = Tokens.Space.scale[3]
    static let subToDayLine = Tokens.Space.scale[5]
    static let hourToLeaf = Tokens.Space.scale[3]
}
