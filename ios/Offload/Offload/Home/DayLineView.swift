import SwiftUI
import OffloadCore

/// The day line (design_spec §5.2). Closed: one line, bold time then name, entries joined by a middle dot; names drop
/// from the end first, then whole entries fold into "+k"; never an ellipsis. Open (a tap): one row per entry under
/// "Şimdi", the free stretch under a row, "sonrası boş" at the end; the height grows on `stack` and each row comes
/// down from the line in turn (recorded dayline.open / dayline.close).
struct DayLineView: View {
    @Environment(\.world) private var world
    let entries: [DayEntry]
    let day: Day
    var now: ClockTime? = nil
    var open = false
    var onTap: () -> Void = {}
    /// Where each piece sits in the closed line and in the open day (measured on the two forms, drawn unseen).
    @State private var closedAt: [String: CGRect] = [:]
    @State private var openAt: [String: CGRect] = [:]
    @State private var origin = OriginBox()
    /// Each piece on its own `stack` spring, 0 = the line, 1 = the day (StaggerDriver): what fades out leaves at once,
    /// what comes in waits its row's turn (core.js placeDay); a piece still in flight turns at once.
    @State private var driver = StaggerDriver(Tokens.Motion.stack)

    var body: some View {
        let S = Tokens.Surfaces.self
        ZStack(alignment: .topLeading) {
            // The two forms, unseen: they only measure where every piece sits (the native type, not the prototype's).
            Group {
                closed.onPreferenceChange(DayPieceKey.self) { v in MainActor.assumeIsolated { closedAt = v } }
                openForm.onPreferenceChange(DayPieceKey.self) { v in MainActor.assumeIsolated { openAt = v } }
            }
            .hidden()
            .accessibilityHidden(true)
            // One element per piece: from its place in the sentence to its row in the day, each on its own `stack`
            // spring with the stagger by row (core.js placeDay); pieces only one form has fade at their place.
            let _ = driver.seed(open ? 1 : 0)
            ForEach(pieces, id: \.key) { piece($0) }
        }
        .onChange(of: open) { _, open in place(open) }
        .coordinateSpace(.named(DayPieceKey.space))
        // minHeight 0, top-aligned: the host takes the live height while the unseen open form is taller, and the
        // pieces keep their places (a centred overflow would push the closed line out of its own box).
        .frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .topLeading)
        .modifier(AnimatedHeight(height: open ? openHeight : S.day.size[1].pt, key: nil))
        .clipped()
        .motionProbe(".o-day")
        .motionOrigin(origin)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: entries.map { Words.time($0.start, on: day) + " " + $0.title }.joined(separator: ", ")))
        .accessibilityAddTraits(.isButton)
        .padding(.horizontal, Tokens.Space.gutter)
        .contentShape(Rectangle())
        .pressTap(scale: 1, onTap)
        .animation(Anim.spring(Tokens.Motion.stack), value: open)
    }

    // MARK: Pieces

    /// A piece of the line or the day: its text and style, its key, its row in the open day (the stagger order) and
    /// its child index in the prototype's host (the recording's key).
    struct Piece {
        let key: String
        let text: String
        let role: Tokens.TextRole
        let color: Color
        let row: Int
        let child: Int
    }

    private var pieces: [Piece] {
        let T = Tokens.Text.self, S = Tokens.Surfaces.self, a = world.palette.fg
        var out: [Piece] = [], row = 0
        let n = entries.count
        // core.js mountDay adds per entry time, name, length, separator; then the fold, now, its name, the free
        // rows in order, the evening: the recording's nth-child keys follow that order.
        var free = 0
        for r in rows {
            let k = r.key
            let child: (Int, Int, Int?) = k == "now" ? (4 * n + 2, 4 * n + 3, nil) : k == "end" ? (0, 0, nil)
                : { let i = Int(k.dropFirst())!; return (4 * i + 1, 4 * i + 2, 4 * i + 3) }()
            out.append(Piece(key: k + ".t", text: Words.time(r.time, on: day), role: T.daylineTime, color: a.color, row: row, child: child.0))
            out.append(Piece(key: k + ".n", text: r.title, role: T.daylineName, color: world.resolve((r.end ? S.dayEnd : S.dayName).text!, area: a).color, row: row, child: child.1))
            if let l = r.length {
                out.append(Piece(key: k + ".d", text: Words.length(minutes: l), role: T.daylineName, color: world.resolve(S.dayLength.text!, area: a).color, row: row, child: child.2 ?? 0))
            }
            if let f = r.free {
                row += 1; free += 1
                out.append(Piece(key: k + ".f", text: String(localized: "dayline.free \(Words.length(minutes: f, short: true, whole: true))"),
                                 role: T.daylineFree, color: world.resolve(S.dayFree.text!, area: a).color, row: row, child: 4 * n + 3 + free))
            }
            row += 1
        }
        // The closed line's own pieces: the separators and "+k".
        for i in entries.indices {
            out.append(Piece(key: "e\(i).s", text: "·", role: T.dayline, color: world.resolve(S.daySep.text!, area: a).color,
                             row: out.first { $0.key == "e\(i).t" }?.row ?? 0, child: 4 * i + 4))
        }
        out.append(Piece(key: "fold", text: "+\(entries.count - shownInLine)", role: T.daylineName, color: world.resolve(S.daySep.text!, area: a).color, row: 0, child: 4 * n + 1))
        return out
    }

    /// How many entries the closed line shows (the rest fold into "+k"): the measured line has their times.
    private var shownInLine: Int { entries.indices.filter { closedAt["e\($0).t"] != nil }.count }

    /// The last open row's index: closing staggers from the bottom (rows − row).
    private var lastRow: Int { pieces.map(\.row).max() ?? 0 }

    @ViewBuilder private func piece(_ p: Piece) -> some View {
        let c = closedAt[p.key], o = openAt[p.key]
        // A piece only one form has waits at the other's place, a little higher (core.js: now and evening −6, a length −6,
        // a free row −6); the closed-only ones stay where the line had them.
        let lift: CGFloat = p.key.hasSuffix(".s") || p.key == "fold" ? 0 : 6
        let shut = c ?? o.map { $0.offsetBy(dx: 0, dy: -lift) } ?? .zero
        let day = o ?? c ?? .zero
        Text(verbatim: p.text).modifier(TextRoleModifier(role: p.role))
            .foregroundStyle(p.color)
            .lineLimit(1).fixedSize()
            .modifier(DayPieceMove(driver: driver, id: p.key, shut: shut, day: day, shown: (c != nil ? 1 : 0, o != nil ? 1 : 0),
                                   key: p.child > 0 ? ".o-day>:nth-child(\(p.child))" : nil, origin: origin))
    }

    /// Every piece to the line (0) or the day (1); what will be seen waits its row's turn (from the top opening, from
    /// the bottom closing), what will not leaves at once.
    private func place(_ open: Bool) {
        driver.go(to: open ? 1 : 0, delays: pieces.map { p in
            let visible = open ? openAt[p.key] != nil : closedAt[p.key] != nil, r = Double(p.row)
            // core.js:1922 placeDay: min(160, row × 26) ms (Tokens.StackStagger).
            return (p.key, visible ? min(Tokens.StackStagger.max, (open ? r : Double(lastRow) - r) * Tokens.StackStagger.perRow) : 0)
        })
    }

    // MARK: Closed

    private var closed: some View {
        ViewThatFits(in: .horizontal) {
            ForEach((0...entries.count).reversed(), id: \.self) { shown in line(shown: shown) }
        }
        .frame(maxWidth: .infinity, minHeight: Tokens.Surfaces.day.size[1].pt, maxHeight: Tokens.Surfaces.day.size[1].pt, alignment: .leading)
    }

    private func line(shown: Int) -> some View {
        let T = Tokens.Text.self, S = Tokens.Surfaces.self, a = world.palette.fg
        return HStack(spacing: 0) {
            ForEach(Array(entries.prefix(shown).enumerated()), id: \.offset) { i, e in
                if i > 0 {
                    Text(verbatim: "·").modifier(TextRoleModifier(role: T.dayline))
                        .foregroundStyle(world.resolve(S.daySep.text!, area: a).color)
                        .dayPiece("e\(i - 1).s")
                        .frame(width: Tokens.DayLine.sepWidth)
                }
                Text(verbatim: Words.time(e.start, on: day)).modifier(TextRoleModifier(role: T.daylineTime))
                    .foregroundStyle(world.palette.fg.color)
                    .dayPiece("e\(i).t")
                Text(verbatim: e.title).modifier(TextRoleModifier(role: T.daylineName))
                    .foregroundStyle(world.resolve(S.dayName.text!, area: a).color)
                    .dayPiece("e\(i).n")
                    .padding(.leading, Tokens.DayLine.nameGap)
            }
            if shown < entries.count {
                if shown > 0 {
                    Text(verbatim: "·").modifier(TextRoleModifier(role: T.dayline))
                        .foregroundStyle(world.resolve(S.daySep.text!, area: a).color)
                        .dayPiece("e\(shown - 1).s")
                        .frame(width: Tokens.DayLine.sepWidth)
                }
                Text(verbatim: "+\(entries.count - shown)").modifier(TextRoleModifier(role: T.daylineName))
                    .foregroundStyle(world.resolve(S.daySep.text!, area: a).color)
                    .dayPiece("fold")
            }
        }
        .lineLimit(1)
        .fixedSize()
    }

    // MARK: Open

    struct OpenRow { var time: ClockTime; var title: String; var length: Int?; var free: Int?; var end = false; var key = "" }

    /// Şimdi, each entry with its length and the free stretch after it, then "sonrası boş".
    private var rows: [OpenRow] {
        let minGap = DaySettings().minGapMinutes
        let nowMin = now.map { $0.hour * 60 + $0.minute }
        func free(_ from: Int, _ to: Int?) -> Int? { to.map { $0 - from }.flatMap { $0 >= minGap ? $0 : nil } }
        var out: [OpenRow] = []
        if let n = now, let nm = nowMin {
            out.append(OpenRow(time: n, title: String(localized: "dayline.now"), length: nil, free: free(nm, entries.first.map { $0.start.hour * 60 + $0.start.minute }), key: "now"))
        }
        for (i, e) in entries.enumerated() {
            let next = i + 1 < entries.count ? entries[i + 1].start.hour * 60 + entries[i + 1].start.minute : nil
            out.append(OpenRow(time: e.start, title: e.title, length: e.end - (e.start.hour * 60 + e.start.minute), free: free(e.end, next), key: "e\(i)"))
        }
        if let last = entries.last, let t = ClockTime(hour: min(23, last.end / 60), minute: last.end % 60) {
            out.append(OpenRow(time: t, title: String(localized: "dayline.after"), length: nil, free: nil, end: true, key: "end"))
        }
        return out
    }

    private var openHeight: CGFloat {
        let D = Tokens.DayLine.self
        // The host is the last row's top + tailPad (core.js mountDay: host = rows + 22).
        return D.firstY + rows.dropLast().map { D.row + ($0.free != nil ? D.gapRow : 0) }.reduce(0, +) + D.tailPad
    }

    /// The open day as rows (measured unseen; the pieces drawn are DayLineView.piece).
    private var openForm: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, r in row(r) }
        }
        .padding(.top, Tokens.DayLine.firstY)
        .fixedSize()
    }

    private func row(_ r: OpenRow) -> some View {
        let T = Tokens.Text.self, S = Tokens.Surfaces.self, D = Tokens.DayLine.self, a = world.palette.fg
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                Text(verbatim: Words.time(r.time, on: day)).modifier(TextRoleModifier(role: T.daylineTime))
                    .foregroundStyle(world.palette.fg.color)
                    .dayPiece(r.key + ".t")
                    .frame(width: D.nameX, alignment: .leading)
                Text(verbatim: r.title).modifier(TextRoleModifier(role: T.daylineName))
                    .foregroundStyle(world.resolve((r.end ? S.dayEnd : S.dayName).text!, area: a).color)
                    .dayPiece(r.key + ".n")
                if let l = r.length {
                    Text(verbatim: Words.length(minutes: l)).modifier(TextRoleModifier(role: T.daylineName))
                        .foregroundStyle(world.resolve(S.dayLength.text!, area: a).color)
                        .dayPiece(r.key + ".d")
                        .padding(.leading, D.lengthGap)
                }
            }
            .frame(height: T.daylineTime.lineHeight ?? T.daylineTime.size, alignment: .leading)
            if let f = r.free {
                Text(verbatim: String(localized: "dayline.free \(Words.length(minutes: f, short: true, whole: true))"))
                    .modifier(TextRoleModifier(role: T.daylineFree))
                    .foregroundStyle(world.resolve(S.dayFree.text!, area: a).color)
                    .dayPiece(r.key + ".f")
                    .padding(.leading, D.nameX)
                    .frame(height: D.gapRow, alignment: .topLeading)
            }
        }
        .frame(height: D.row + (r.free != nil ? D.gapRow : 0), alignment: .topLeading)
    }
}

/// The pieces' frames in the day line's own space, by key (DayLineView measures its two forms with them).
struct DayPieceKey: PreferenceKey {
    static let space = "dayline"
    static let defaultValue: [String: CGRect] = [:]
    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) { value.merge(nextValue()) { $1 } }
}

extension View {
    fileprivate func dayPiece(_ key: String) -> some View {
        background(GeometryReader { g in Color.clear.preference(key: DayPieceKey.self, value: [key: g.frame(in: .named(DayPieceKey.space))]) })
    }
}

/// One day-line piece between its place in the line (0) and in the day (1) on its own spring (StaggerDriver): its
/// rect and its opacity (seen in the line, seen in the day) follow the one progress, as the prototype's x, y and o
/// channels do on one spring. Logged in the motion space under the recording's key.
struct DayPieceMove: ViewModifier {
    let driver: StaggerDriver
    let id: String
    let shut: CGRect
    let day: CGRect
    let shown: (line: Double, day: Double)
    let key: String?
    let origin: OriginBox

    func body(content: Content) -> some View {
        let p = driver.value(id), t = Morph.lerp(shut, day, p), a = max(0, min(1, Morph.lerp(shown.line, shown.day, p)))
        let o = origin.p, r = CGRect(x: o.x + t.minX, y: o.y + t.minY, width: t.width, height: t.height)
        if let key { MainActor.assumeIsolated { MotionProbe.shared.log(key, r, opacity: a) } }
        return content.offset(x: t.minX, y: t.minY).opacity(a)
    }
}
