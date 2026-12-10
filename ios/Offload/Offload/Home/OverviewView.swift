import SwiftUI
import OffloadCore

/// The deadline overview (design_spec §5.9): over the blurred home, from the strip's label or its "Hepsi" card; a tap
/// outside closes it. One card: the kicker, the count as a title, then each deadline day (leaf, day name, days left)
/// with its rows (mark, title, the deadline's time).
struct OverviewView: View {
    @Environment(\.world) private var world
    let items: [StripItem]
    let today: Day
    /// Closes the sheet (a tap outside the card, or the escape gesture).
    var onClose: () -> Void = {}
    /// False when the sheet's morph plate draws the card's ground (HomeWithPop's SheetLayer).
    var plated = true
    /// The card's frame in the sheet's own space (the full screen), for the plate to grow to.
    var onCard: (CGRect) -> Void = { _ in }
    /// A row tapped (§73, batch 2.1): its thing's id and the row's frame in the sheet's space.
    var onOpen: ((String, CGRect) -> Void)? = nil
    @State private var rowFrames: [String: CGRect] = [:]

    var body: some View {
        let S = Tokens.Surfaces.self, c = S.overviewCard
        let days = Dictionary(grouping: items, by: \.day).sorted { $0.key < $1.key }
        GeometryReader { geo in
        ScrollView {
            VStack(alignment: .leading, spacing: c.gap) {
                VStack(alignment: .leading, spacing: Tokens.Gap.Header.dateToSentence) {
                    Text(verbatim: Words.capitalized(String(localized: "strip.label").lowercased(with: Words.textLocale))).modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                        .foregroundStyle(world.resolve(S.overviewLeft.text!, area: world.palette.fg).color)
                    Text(verbatim: Words.capitalized(String(localized: "overview.title \(items.count) \(Words.spelled(items.count))")))
                        .modifier(TextRoleModifier(role: Self.title))
                        .foregroundStyle(world.resolve(S.overviewDayname.text!, area: world.palette.fg).color)
                }
                ForEach(days, id: \.key) { day, its in
                    VStack(alignment: .leading, spacing: Tokens.Sheet.dayheadToRow) {
                        HStack(spacing: S.overviewDayhead.gap) {
                            LeafView(area: its[0].area, weekday: its[0].weekday, day: its[0].dayNumber)
                            Text(verbatim: day == today ? String(localized: "day.today") : Words.weekdayLong(day))
                                .modifier(TextRoleModifier(role: Tokens.Text.overviewDayName))
                                .foregroundStyle(world.resolve(S.overviewDayname.text!, area: world.palette.fg).color)
                            Spacer(minLength: 0)
                            Text(verbatim: day == today ? String(localized: "day.today").lowercased(with: Words.textLocale) : its[0].due)
                                .modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                                .foregroundStyle(world.resolve(S.overviewLeft.text!, area: world.palette.fg).color)
                        }
                        ForEach(its) { it in row(it) }
                    }
                }
            }
            .padding(EdgeInsets(top: c.padding[0], leading: c.padding[3], bottom: c.padding[2], trailing: c.padding[1]))
            .background(Plate(surface: c).opacity(plated ? 1 : 0))
            .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named(sheetSpace)) }) { onCard($0) }
            .contentShape(Rectangle()).onTapGesture {}   // taps on the card stay on the card
            .accessibilityElement(children: .contain)   // a container: its rows keep their own identifiers
            .accessibilityIdentifier("overview.card")   // UI tests: the sheet is open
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

    /// The sheet card's top as a frame share, kept clear of the top (Tokens.Sheet).
    static var sheetTop: CGFloat { Tokens.Sheet.top }

    /// .o-pop-title: the display size × Sheet.titleSizeShare, line height × Sheet.titleLineHeight.
    static let title = Tokens.TextRole(size: Tokens.Text.headerSentence.size * Tokens.Sheet.titleSizeShare, cssWeight: Tokens.Text.headerSentence.cssWeight,
                                       lineHeight: Tokens.Text.headerSentence.size * Tokens.Sheet.titleSizeShare * Tokens.Sheet.titleLineHeight,
                                       tracking: Tokens.Text.headerSentence.tracking)

    private func row(_ it: StripItem) -> some View {
        let S = Tokens.Surfaces.self, a = world.marks[it.area]
        return HStack(spacing: 0) {
            MarkView(area: it.area, state: .open).frame(width: S.rowMark.size[0].pt)
            Text(verbatim: it.title).modifier(TextRoleModifier(role: Tokens.Text.overviewRowTitle)).lineLimit(1)
                .foregroundStyle(world.resolve(S.overviewRowTitle.text!, area: a).color)
            Spacer(minLength: 0)
            Text(verbatim: it.hour).modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                .foregroundStyle(world.resolve(S.overviewRowHour.text!, area: a).color)
                .padding(.trailing, S.overviewRowHour.padding[1])
        }
        .frame(minHeight: Tokens.Surfaces.piece.size[1].pt)
        .background(Plate(surface: S.overviewRow, area: a))
        .onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named(sheetSpace)) }) { rowFrames[it.id] = $0 }
        .pressTap { onOpen?(it.id, rowFrames[it.id] ?? .zero) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(it.title), \(it.hour)")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("overview.row." + it.id)
    }
}
