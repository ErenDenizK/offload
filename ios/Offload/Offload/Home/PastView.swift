import SwiftUI
import OffloadCore

/// The past (design_spec §5.9): from "Dün n şey kapandı", over the blurred home, a tap outside closes it. This week
/// (Monday … yesterday) as stacks, newest first, each day's closed things inside; "Geçen hafta" turns to the week before.
struct PastView: View {
    @Environment(\.world) private var world
    let state: OffloadState
    let today: Day
    /// Closes the sheet (a tap outside the card, or the escape gesture).
    var onClose: () -> Void = {}
    /// False when the sheet's morph plate draws the card's ground (HomeWithPop's SheetLayer).
    var plated = true
    /// The card's frame in the sheet's own space (the full screen), for the plate to grow to.
    var onCard: (CGRect) -> Void = { _ in }
    @State private var weeksBack = 0
    @State private var open: Set<String> = []

    private var range: (from: Day, to: Day) {
        let monday = today.adding(days: -Weekday.allCases.firstIndex(of: today.weekday)!)
        if weeksBack == 0 { return (monday, today.adding(days: -1)) }
        let m = monday.adding(days: -7 * weeksBack)
        return (m, m.adding(days: 6))
    }

    private var days: [GroupModel] {
        let r = range
        return Views.history(state).filter { $0.day >= r.from && $0.day <= r.to }.map { d in
            GroupModel(id: "past:" + d.day.iso,
                       name: d.day == today.adding(days: -1) ? String(localized: "day.yesterday") : Words.capitalized(Words.weekdayLong(d.day)),
                       areas: d.things.prefix(3).map { Tokens.AreaKey($0.area) }, count: d.things.count,
                       items: d.things.map { (id: $0.id.rawValue, area: Tokens.AreaKey($0.area), title: $0.title) })
        }
    }

    var body: some View {
        let S = Tokens.Surfaces.self, c = S.pastCard
        GeometryReader { geo in
            ScrollView {
                VStack(alignment: .leading, spacing: c.gap) {
                    VStack(alignment: .leading, spacing: Tokens.Gap.Header.dateToSentence) {
                        Text(String(localized: "past.kicker")).modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                            .foregroundStyle(world.resolve(S.pastRange.text!, area: world.palette.fg).color)
                        HStack(alignment: .firstTextBaseline) {
                            Text(verbatim: weeksBack == 0 ? String(localized: "past.thisWeek") : String(localized: "past.lastWeek"))
                                .modifier(TextRoleModifier(role: OverviewView.title))
                                .foregroundStyle(world.resolve(S.pastTitle.text!, area: world.palette.fg).color)
                            Spacer(minLength: 0)
                            Text(verbatim: Words.range(range.from, range.to)).modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                                .foregroundStyle(world.resolve(S.pastRange.text!, area: world.palette.fg).color)
                        }
                    }
                    // The stacks keep their own bottom room (groupToRow); between them only rowToRow.
                    VStack(spacing: Tokens.Gap.Today.rowToRow) {
                    ForEach(days) { g in
                        GroupView(group: g, open: open.contains(g.id), showsSign: false, onTitle: {
                            withAnimation(Anim.spring(Tokens.Motion.stack)) {
                                if open.contains(g.id) { open.remove(g.id) } else { open.insert(g.id) }
                            }
                        })
                    }
                    }
                    .padding(.bottom, -(Tokens.Gap.Today.groupToRow - Tokens.Gap.Today.rowToRow))
                    if days.isEmpty {
                        Text(String(localized: "past.none")).modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                            .foregroundStyle(world.resolve(S.pastRange.text!, area: world.palette.fg).color)
                    }
                    Text(verbatim: weeksBack == 0 ? String(localized: "past.lastWeek") : String(localized: "past.thisWeek"))
                        .modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                        .foregroundStyle(world.resolve(S.pastMore.text!, area: world.palette.fg).color)
                        .frame(minHeight: S.pastMore.size[2].pt)
                        .contentShape(Rectangle())
                        .pressTap { withAnimation(Anim.spring(Tokens.Motion.menu)) { weeksBack = weeksBack == 0 ? 1 : 0; open = [] } }
                }
                .padding(EdgeInsets(top: c.padding[0], leading: c.padding[3], bottom: c.padding[2], trailing: c.padding[1]))
                .background(Plate(surface: c).opacity(plated ? 1 : 0))
                .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named(sheetSpace)) }) { onCard($0) }
                .contentShape(Rectangle()).onTapGesture {}   // taps on the card stay on the card
                .padding(.horizontal, Tokens.Space.gutter)
                .padding(.top, OverviewView.sheetTop)
                .padding(.bottom, Tokens.Motion.PopPlace.topMin)
                // Outside the card (inside this full-screen scroll view) a tap closes the sheet, as the scrim does.
                .background { Color.clear.contentShape(Rectangle()).onTapGesture(perform: onClose) }
                .accessibilityAction(.escape, onClose)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
        }
        .coordinateSpace(.named(sheetSpace))
    }
}
