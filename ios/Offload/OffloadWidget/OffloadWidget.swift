import SwiftUI
import WidgetKit

/// The deadline horizon on the home screen (Eren's own idea): what the home's deadline strip shows, the next
/// deadlines with their leaf and the days left, in the world's tones. Calm: no count, no red, nothing past.
/// Tapping it opens the app. Its data is the app's read-only copy (WidgetShare).
@main
struct OffloadWidgets: WidgetBundle {
    var body: some Widget { DeadlineWidget() }
}

struct DeadlineWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetShare.kind, provider: Provider()) { entry in
            DeadlineView(entry: entry)
                .containerBackground(for: .widget) {
                    LinearGradient(colors: [entry.snapshot.groundTop.color, entry.snapshot.groundDeep.color], startPoint: .top, endPoint: .bottom)
                }
        }
        .configurationDisplayName(Text(verbatim: "Teslimler"))
        .description(Text(verbatim: "Yaklaşan teslimlerin, ana ekranda."))
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct Entry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: .now, snapshot: .sample) }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(Entry(date: .now, snapshot: context.isPreview ? .sample : (WidgetShare.read() ?? .sample)))
    }
    /// One entry now and one at each of the next seven midnights: the days left change at midnight only.
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let s = WidgetShare.read() ?? .empty
        let cal = Calendar.current, start = cal.startOfDay(for: .now)
        let dates = [Date.now] + (1...7).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
        completion(Timeline(entries: dates.map { Entry(date: $0, snapshot: s) }, policy: .after(dates.last!)))
    }
}

/// The items still ahead on the entry's day, each with its word ("23:59", "5 gün").
private func ahead(_ s: WidgetSnapshot, on date: Date) -> [(item: WidgetSnapshot.Item, due: String)] {
    let cal = Calendar.current, today = cal.startOfDay(for: date)
    let f = DateFormatter(); f.calendar = cal; f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd"
    return s.items.compactMap { it in
        guard let d = f.date(from: it.day), let n = cal.dateComponents([.day], from: today, to: cal.startOfDay(for: d)).day, n >= 0 else { return nil }
        if n == 0 { return (it, it.onTheDay) }
        return (it, n < s.daysWords.count ? s.daysWords[n] : s.daysWords.last ?? "")
    }
}

struct DeadlineView: View {
    let entry: Entry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let s = entry.snapshot, items = ahead(s, on: entry.date.addingTimeInterval(s.clockOffset))
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: s.label.uppercased(with: Locale(identifier: "tr")))
                .font(.system(size: 11, weight: .semibold)).tracking(1.1)
                .foregroundStyle(s.fg3.color)
            if items.isEmpty {
                Spacer(minLength: 0)
                Text(verbatim: s.none).font(.system(size: 14)).foregroundStyle(s.fg2.color)
                Spacer(minLength: 0)
            } else if family == .systemSmall {
                card(items[0].item, due: items[0].due)
            } else {
                HStack(spacing: 8) {
                    ForEach(Array(items.prefix(2).enumerated()), id: \.offset) { _, x in card(x.item, due: x.due) }
                    if items.count == 1 { Color.clear.frame(maxWidth: .infinity) }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private func card(_ it: WidgetSnapshot.Item, due: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Leaf(item: it)
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: due).font(.system(size: 13, weight: .semibold)).foregroundStyle(it.dueText.color)
                    Text(verbatim: it.areaName).font(.system(size: 12, weight: .semibold)).foregroundStyle(it.areaText.color)
                }
                .lineLimit(1)
            }
            Spacer(minLength: 0)
            Text(verbatim: it.title).font(.system(size: 15, weight: .semibold)).foregroundStyle(it.titleText.color)
                .lineLimit(2).minimumScaleFactor(0.9)
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(it.card.color))
    }
}

/// The small leaf: the weekday on its band, the day's number below.
private struct Leaf: View {
    let item: WidgetSnapshot.Item
    var body: some View {
        VStack(spacing: 0) {
            Text(verbatim: item.weekday.uppercased(with: Locale(identifier: "tr")))
                .font(.system(size: 7, weight: .bold)).tracking(0.4)
                .foregroundStyle(item.leafBandText.color)
                .frame(width: 28, height: 10).background(item.leafBand.color)
            Text(verbatim: item.dayNumber).font(.system(size: 14, weight: .bold))
                .foregroundStyle(item.leafDayText.color)
                .frame(width: 28, height: 20)
        }
        .background(item.leafDay.color)
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}

extension WidgetSnapshot.Tone {
    var color: Color { Color(.sRGB, red: r, green: g, blue: b, opacity: a) }
    init(hex: UInt32, _ a: Double = 1) { self.init(r: Double(hex >> 16 & 255) / 255, g: Double(hex >> 8 & 255) / 255, b: Double(hex & 255) / 255, a: a) }
}

extension WidgetSnapshot {
    /// Before the app has written its copy: the label and the quiet line only, in the stone world's ground.
    static let empty = WidgetSnapshot(madeOn: "", daysWords: [], label: "Teslimler", none: "Teslim yok.",
                                      groundTop: .init(hex: 0x2e1d2e), groundDeep: .init(hex: 0x1b121c),
                                      fg2: .init(hex: 0xddd0d4), fg3: .init(hex: 0xbbacbc), items: [])

    /// Fake data for the gallery and previews (never his).
    static var sample: WidgetSnapshot {
        let cal = Calendar.current, f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX")
        func day(_ n: Int) -> String { f.string(from: cal.date(byAdding: .day, value: n, to: .now)!) }
        let lilac = (card: Tone(hex: 0x4a3a52), area: Tone(hex: 0xc7a8f0), band: Tone(hex: 0xc9b3ee))
        let butter = (card: Tone(hex: 0x4d4238), area: Tone(hex: 0xf0d48a), band: Tone(hex: 0xf3dc9a))
        func item(_ id: String, _ t: String, _ area: String, _ n: Int, _ wd: String, _ dn: String, _ on: String, _ c: (card: Tone, area: Tone, band: Tone)) -> Item {
            Item(id: id, title: t, areaName: area, day: day(n), onTheDay: on, weekday: wd, dayNumber: dn,
                 card: c.card, areaText: c.area, dueText: .init(hex: 0xf7eee4), titleText: .init(hex: 0xf7eee4),
                 leafBand: c.band, leafBandText: .init(hex: 0x2a1f2c), leafDay: .init(hex: 0xf3ebe0), leafDayText: .init(hex: 0x2a1f2c))
        }
        var s = empty
        s.daysWords = (0...30).map { "\($0) gün" }; s.none = "Bu hafta teslim yok."
        s.items = [item("a", "Fizik lab raporu", "Okul", 0, "Cmt", "28", "23:59", lilac),
                   item("b", "Kira", "Resmi işler", 5, "Per", "3", "23:59", butter),
                   item("c", "Dönem projesi", "Okul", 6, "Cum", "4", "17:00", lilac)]
        return s
    }
}

#Preview(as: .systemSmall) { DeadlineWidget() } timeline: { Entry(date: .now, snapshot: .sample) }
#Preview(as: .systemMedium) { DeadlineWidget() } timeline: { Entry(date: .now, snapshot: .sample) }
