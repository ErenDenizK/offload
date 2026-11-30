import SwiftUI

/// A stack of things, closed (design_spec §5.6): one plate with the two plates behind (its shadow layers), the pile of
/// up to three marks, the name and the count. Opening is step 7.
struct GroupModel: Identifiable, Sendable {
    let id: String
    let name: String
    let areas: [Tokens.AreaKey]
    let count: Int
    var items: [(id: String, area: Tokens.AreaKey, title: String)] = []
}

struct GroupView: View {
    let group: GroupModel
    var open = false
    /// The pile of marks before the name (the past's day stacks have none).
    var showsSign = true
    var onTitle: () -> Void = {}
    var onPiece: (String) -> Void = { _ in }

    var body: some View {
        let S = Tokens.Surfaces.self
        VStack(spacing: Tokens.Gap.Group.titleToInner) {
            title.contentShape(Rectangle()).pressTap(onTitle)
            if open {
                GroupPieces(items: group.items, onPiece: onPiece)
                    .padding(EdgeInsets(top: S.groupInner.padding[0], leading: S.groupInner.padding[3], bottom: S.groupInner.padding[2], trailing: S.groupInner.padding[1]))
                    .transition(.opacity.combined(with: .scale(scale: GroupPieces.spreadScale, anchor: .top)))
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
        // The body grows on `stack` frame by frame (rows below follow the live height).
        .modifier(AnimatedHeight(height: S.groupTitle.size[1].pt + (open ? GroupPieces.height(group.items) + S.groupInner.padding[0] + S.groupInner.padding[2] : 0),
                                 key: "[data-k=\"stack:\(group.id)\"]"))
        .background(Plate(surface: open ? S.groupOpen : S.group))
        // A closed stack keeps the depth of its deepest back plate below it (the plates read as a stack); open, the
        // plates slide under and the room goes.
        .padding(.bottom, open ? 0 : Tokens.Gap.Today.groupToRow - Tokens.Gap.Today.rowToRow)
    }

    @ViewBuilder private var title: some View {
        let S = Tokens.Surfaces.self, G = Tokens.Gap.Group.self, T = Tokens.Text.self
        let piles = [S.groupPile2, S.groupPile1, S.groupPile0]
        let order = [2, 1, 0]
        HStack(spacing: G.signToHead) {
            if showsSign { sign(piles: piles, order: order) }
            Text(verbatim: group.name).modifier(TextRoleModifier(role: T.groupName))
                .foregroundStyle(S.groupName.text!.resolve(Tokens.Palette.fg).color)
            Spacer(minLength: 0)
            Text(verbatim: "\(group.count)").modifier(TextRoleModifier(role: T.groupCount))
                .foregroundStyle(S.groupCount.text!.resolve(Tokens.Palette.fg).color)
        }
        .padding(EdgeInsets(top: S.groupTitle.padding[0], leading: G.titleToSign, bottom: S.groupTitle.padding[2], trailing: G.countToEnd))
        .frame(height: S.groupTitle.size[1].pt)
    }

    static let loneShift = Tokens.Pile.loneShift
    /// The theme's pile rules: a lone mark moves (loneShift); in a pair the second one does (pairSecondShift).
    static func shift(_ i: Int, of n: Int) -> CGSize {
        if n == 1 { return Tokens.Pile.loneShift }
        if n == 2, i == 1 { return Tokens.Pile.pairSecondShift }
        return .zero
    }

    private func sign(piles: [Surface], order: [Int]) -> some View {
        let S = Tokens.Surfaces.self
        return ZStack(alignment: .topLeading) {
                ForEach(Array(zip(order, piles)), id: \.0) { i, p in
                    if i < group.areas.count {
                        MarkView(area: group.areas[i], state: .open)
                            .scaleEffect(p.size[0].pt / Tokens.Marks.drawnSize)
                            .frame(width: p.size[0].pt, height: p.size[1].pt)
                            .rotationEffect(.degrees(p.rotation))
                            .cssFilters(p.filters)
                            .offset(x: (p.origin?.x ?? 0) + Self.shift(i, of: group.areas.count).width,
                                    y: (p.origin?.y ?? 0) + Self.shift(i, of: group.areas.count).height)
                    }
                }
            }
            .frame(width: S.groupSign.size[0].pt, height: S.groupSign.size[1].pt, alignment: .topLeading)
    }
}

/// An open group's pieces by the measured rule (design_spec §5.6): ≤ 3 things full rows, 4–8 half rows, ≥ 9 squares
/// for names that fit a square (fitting pieces first), the rest full rows.
struct GroupPieces: View {
    let items: [(id: String, area: Tokens.AreaKey, title: String)]
    var onPiece: (String) -> Void = { _ in }
    static let spreadScale = Tokens.Motion.StackPieces.spreadScale

    var body: some View {
        let S = Tokens.Surfaces.self, gap = S.groupInner.gap
        GeometryReader { geo in
            let rows = Self.layout(items, width: geo.size.width)
            VStack(spacing: gap) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    HStack(spacing: gap) {
                        ForEach(row, id: \.id) { piece($0, square: rows.count > 0 && Self.isSquare(row)) }
                    }
                }
            }
        }
        .frame(height: Self.height(items))
    }

    static func isSquare(_ row: [(id: String, area: Tokens.AreaKey, title: String)]) -> Bool { row.count == 4 }

    static func fits(_ title: String) -> Bool {
        let r = Tokens.Text.pieceFull
        let f = UIFont.systemFont(ofSize: r.size, weight: UIFont.Weight(r.uiWeight))
        return (title as NSString).size(withAttributes: [.font: f]).width <= Tokens.Surfaces.pieceSquareTitle.size[0].pt
    }

    static func layout(_ items: [(id: String, area: Tokens.AreaKey, title: String)], width: CGFloat) -> [[(id: String, area: Tokens.AreaKey, title: String)]] {
        switch items.count {
        case ...3: return items.map { [$0] }
        case 4...8: return stride(from: 0, to: items.count, by: 2).map { Array(items[$0..<min($0 + 2, items.count)]) }
        default:
            let sq = items.filter { fits($0.title) }, rest = items.filter { !fits($0.title) }
            return stride(from: 0, to: sq.count, by: 4).map { Array(sq[$0..<min($0 + 4, sq.count)]) } + rest.map { [$0] }
        }
    }

    static func height(_ items: [(id: String, area: Tokens.AreaKey, title: String)]) -> CGFloat {
        let S = Tokens.Surfaces.self, rows = layout(items, width: 0)
        let h = rows.map { isSquare($0) ? S.pieceSquare.size[1].pt : S.piece.size[1].pt }.reduce(0, +)
        return h + S.groupInner.gap * CGFloat(max(0, rows.count - 1))
    }

    private func piece(_ it: (id: String, area: Tokens.AreaKey, title: String), square: Bool) -> some View {
        let S = Tokens.Surfaces.self, a = Tokens.areaColor(it.area)
        let content = Group {
            if square {
                VStack(alignment: .leading, spacing: 0) {
                    MarkView(area: it.area, state: .open)
                    Spacer(minLength: 0)
                    Text(verbatim: it.title).modifier(TextRoleModifier(role: Tokens.Text.rowTitle)).lineLimit(1)
                }
                .padding(Tokens.Gap.Group.innerToPiece)
                .frame(maxWidth: .infinity, minHeight: S.pieceSquare.size[1].pt, maxHeight: S.pieceSquare.size[1].pt, alignment: .topLeading)
            } else {
                HStack(spacing: 0) {
                    MarkView(area: it.area, state: .open).frame(width: S.rowMark.size[0].pt)
                    Text(verbatim: it.title).modifier(TextRoleModifier(role: Tokens.Text.rowTitle)).lineLimit(1)
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, minHeight: S.piece.size[1].pt, maxHeight: S.piece.size[1].pt)
            }
        }
        return content
            .foregroundStyle(S.piece.text!.resolve(a).color)
            .background(Plate(surface: square ? S.pieceSquare : S.piece, area: a))
            .popSource(it.id)
            .modifier(Landing(id: it.id)).environment(\.placedArea, a)
            .id(it.id)
            .pressTap { onPiece(it.id) }
    }
}
