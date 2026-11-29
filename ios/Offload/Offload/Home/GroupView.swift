import SwiftUI

/// A stack of things, closed (design_spec §5.6): one plate with the two plates behind (its shadow layers), the pile of
/// up to three marks, the name and the count. Opening is step 7.
struct GroupModel: Identifiable, Sendable {
    let id: String
    let name: String
    let areas: [Tokens.AreaKey]
    let count: Int
}

struct GroupView: View {
    let group: GroupModel

    var body: some View {
        let S = Tokens.Surfaces.self, G = Tokens.Gap.Group.self, T = Tokens.Text.self
        let piles = [S.groupPile2, S.groupPile1, S.groupPile0]
        let order = [2, 1, 0]
        HStack(spacing: G.signToHead) {
            ZStack(alignment: .topLeading) {
                ForEach(Array(zip(order, piles)), id: \.0) { i, p in
                    if i < group.areas.count {
                        MarkView(area: group.areas[i], state: .open)
                            .scaleEffect(p.size[0].pt / Tokens.Marks.drawnSize)
                            .frame(width: p.size[0].pt, height: p.size[1].pt)
                            .rotationEffect(.degrees(p.rotation))
                            .cssFilters(p.filters)
                            .offset(x: p.origin?.x ?? 0, y: p.origin?.y ?? 0)
                    }
                }
            }
            .frame(width: S.groupSign.size[0].pt, height: S.groupSign.size[1].pt, alignment: .topLeading)
            Text(verbatim: group.name).modifier(TextRoleModifier(role: T.groupName))
                .foregroundStyle(S.groupName.text!.resolve(Tokens.Palette.fg).color)
            Spacer(minLength: 0)
            Text(verbatim: "\(group.count)").modifier(TextRoleModifier(role: T.groupCount))
                .foregroundStyle(S.groupCount.text!.resolve(Tokens.Palette.fg).color)
        }
        .padding(EdgeInsets(top: S.groupTitle.padding[0], leading: G.titleToSign, bottom: S.groupTitle.padding[2], trailing: G.countToEnd))
        .frame(height: S.groupTitle.size[1].pt)
        .background(Plate(surface: S.group))
    }
}
