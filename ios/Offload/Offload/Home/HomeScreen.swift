import SwiftUI
import OffloadCore

/// The home column (design_spec §5): header, day line, deadline strip with its day bar, then today (the pinned work,
/// rows). Laid out from `HomeData`; scrolls natively. Groups, the waiting stack and later days join in step 7.
struct HomeScreen: View {
    let data: HomeData
    /// The height the header's top room is a share of.
    let height: CGFloat
    var stripPosition: Double = 0
    /// A fixed scroll offset in pt (the Gallery's states); nil = a normal scroll view.
    var fixedScroll: CGFloat? = nil
    /// A tap on a row or card: the thing's id (shares and pins carry their thing's id after the colon).
    var onOpen: (String) -> Void = { _ in }

    var body: some View {
        Group {
            if let y = fixedScroll {
                column.fixedSize(horizontal: false, vertical: true).offset(y: -y)
                    .frame(minHeight: 0, maxHeight: .infinity, alignment: .top).clipped()   // the screen's height, not the column's
            } else {
                ScrollView { column }.scrollIndicators(.hidden)
            }
        }
        .mask(HomeFade())
        .overlay(alignment: .bottomTrailing) {
            // At rest bottom-right, at the frame's distance from the right and bottom edges on any device.
            let f = Tokens.Layout.frame, b = Tokens.Surfaces.bot, o = b.offset
            BotView()
                .padding(.trailing, f.width - o.width - b.size[0].pt)
                .padding(.bottom, f.height - o.height - b.size[1].pt)
        }
    }

    private var column: some View {
        let G = Tokens.Gap.self
        return VStack(alignment: .leading, spacing: 0) {
                HeaderView(date: data.date, sentence: data.sentence, sub: data.sub, height: height)
                DayLineView(entries: data.dayEntries, day: data.now.day)
                    .padding(.top, G.Header.subToDayLine)
                StripView(items: data.deadlines, barDays: data.barDays, today: data.now.day, position: stripPosition, onOpen: onOpen)
                    .padding(.top, G.Home.dayLineToStrip)
                today.padding(.top, G.Home.stripToToday)
        }
    }

    private var today: some View {
        let S = Tokens.Surfaces.self, G = Tokens.Gap.Today.self
        return VStack(alignment: .leading, spacing: G.rowToRow) {
            Text(String(localized: "section.today").uppercased(with: Locale.current))
                .modifier(TextRoleModifier(role: Tokens.Text.sectionLabel))
                .foregroundStyle(S.sectionLabel.text!.resolve(Tokens.Palette.fg).color)
                .padding(EdgeInsets(top: 0, leading: S.sectionLabel.padding[3], bottom: S.sectionLabel.padding[2], trailing: S.sectionLabel.padding[1]))
                .padding(.bottom, G.labelToFirst - G.rowToRow)
            if let w = data.pinned { WorkView(work: w).onTapGesture { onOpen(w.id) } }
            ForEach(data.today) { r in RowView(row: r).onTapGesture { onOpen(HomeScreen.thingID(r.id)) } }
            ForEach(data.groups) { GroupView(group: $0) }
            ForEach(data.picks) { r in RowView(row: r).onTapGesture { onOpen(HomeScreen.thingID(r.id)) } }
            if let w = data.waiting { GroupView(group: w) }
            if !data.ahead.isEmpty {
                label(String(localized: "section.ahead"))
                ForEach(data.ahead) { GroupView(group: $0) }
            }
            if let c = data.closedYesterday {
                let S = Tokens.Surfaces.pastLine
                Text(verbatim: c).modifier(TextRoleModifier(role: Tokens.Text.pastLine))
                    .foregroundStyle(S.text!.resolve(Tokens.Palette.fg).color)
                    .padding(.horizontal, S.padding[1])
                    .frame(height: S.size[1].pt)
            }
        }
        .padding(.horizontal, Tokens.Space.gutter)
    }

    static func thingID(_ rowID: String) -> String { rowID.split(separator: ":").last.map(String.init) ?? rowID }

    private func label(_ s: String) -> some View {
        let S = Tokens.Surfaces.self, G = Tokens.Gap.Today.self
        return Text(verbatim: s.uppercased(with: Locale.current))
            .modifier(TextRoleModifier(role: Tokens.Text.sectionLabel))
            .foregroundStyle(S.sectionLabel.text!.resolve(Tokens.Palette.fg).color)
            .padding(EdgeInsets(top: Tokens.Gap.Home.stripToToday, leading: S.sectionLabel.padding[3], bottom: S.sectionLabel.padding[2], trailing: S.sectionLabel.padding[1]))
            .padding(.bottom, G.labelToFirst - G.rowToRow)
    }
}
