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
    /// The pop's source while a pop is open: that piece is the pop's plate (hidden here, as a row is).
    var popSource: String? = nil

    var body: some View {
        let S = Tokens.Surfaces.self
        VStack(spacing: Tokens.Gap.Group.titleToInner) {
            title.contentShape(Rectangle()).pressTap(onTitle)
                .popSource("stack:" + group.id)   // where the tour bot stops to open it (D59 #21)
            // The pieces are always there: closed, each one is folded into the title (invisible), so opening spreads
            // them out of it and closing gathers them back into it, and a tap mid-way turns each one from where it is.
            GroupPieces(items: group.items, open: open, onPiece: onPiece, popSource: popSource)
                .padding(EdgeInsets(top: S.groupInner.padding[0], leading: S.groupInner.padding[3], bottom: S.groupInner.padding[2], trailing: S.groupInner.padding[1]))
                // D59 #19: gathering (and spreading), the pieces pass behind the header: nothing of them is drawn above
                // the title's bottom edge, so they slide under it instead of over its name and count. Free sideways
                // and below (their scale and the plate's shadow are not cut).
                .mask(alignment: .top) {
                    Rectangle().padding(EdgeInsets(top: -Tokens.Gap.Group.titleToInner, leading: -Self.maskSlack,
                                                   bottom: -Self.maskSlack, trailing: -Self.maskSlack))
                }
                .allowsHitTesting(open)
                .accessibilityHidden(!open)
        }
        // minHeight 0: the frame takes the live height even while the (folded) pieces are taller, top-aligned, so
        // the title and the pieces' slots never move with the height.
        .frame(minHeight: 0, maxHeight: .infinity, alignment: .top)
        // The body grows on `stack` frame by frame (rows below follow the live height).
        .modifier(AnimatedHeight(height: S.groupTitle.size[1].pt + (open ? GroupPieces.height(group.items) + S.groupInner.padding[0] + S.groupInner.padding[2] : 0),
                                 key: nil))
        .motionProbe("[data-k=\"stack:\(group.id)\"]")
        .background(Plate(surface: open ? S.groupOpen : S.group))
        // A closed stack keeps the depth of its deepest back plate below it (the plates read as a stack); open, the
        // plates slide under and the room goes.
        .padding(.bottom, open ? 0 : Tokens.Gap.Today.groupToRow - Tokens.Gap.Today.rowToRow)
    }

    /// How far the pieces' mask reaches past their frame sideways and below (only the top edge cuts).
    static let maskSlack = NativeChoices.groupMaskSlack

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
    /// Where pile `i` of `n` sits in the sign: a lone mark moves by loneShift; a pair takes Eren's own places (front large,
    /// the second diagonal behind, centred: NativeChoices.pairFront / pairBack); three keep the theme's places.
    static func place(_ i: Int, of n: Int, origin: CGPoint) -> CGPoint {
        if n == 2 { return i == 0 ? NativeChoices.pairFront : NativeChoices.pairBack }
        let d = n == 1 ? Tokens.Pile.loneShift : .zero
        return CGPoint(x: origin.x + d.width, y: origin.y + d.height)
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
                            .offset(x: Self.place(i, of: group.areas.count, origin: p.origin ?? .zero).x,
                                    y: Self.place(i, of: group.areas.count, origin: p.origin ?? .zero).y)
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
    var open = true
    var onPiece: (String) -> Void = { _ in }
    var popSource: String? = nil
    static let spreadScale = Tokens.Motion.StackPieces.spreadScale
    /// Each piece on its own `stack` spring (StaggerDriver): spread from the title in reading order, stagger(i);
    /// gather farthest first, 0.6 ×; a piece still in flight turns at once.
    @State private var driver = StaggerDriver(Tokens.Motion.stack)

    var body: some View {
        let S = Tokens.Surfaces.self, gap = S.groupInner.gap
        let _ = driver.seed(open ? 1 : 0)
        GeometryReader { geo in
            let rows = Self.layout(items, width: geo.size.width)
            let tops = Self.tops(rows)
            VStack(spacing: gap) {
                ForEach(Array(rows.enumerated()), id: \.offset) { r, row in
                    HStack(spacing: gap) {
                        ForEach(row, id: \.id) { it in
                            piece(it, square: rows.count > 0 && Self.isSquare(row))
                                .modifier(PieceSpread(driver: driver, id: it.id, rise: tops[r], key: "[data-k=\"\(it.id)\"]"))
                        }
                    }
                }
            }
        }
        .frame(height: Self.height(items))
        .onChange(of: open) { _, open in
            let n = items.count
            driver.go(to: open ? 1 : 0, delays: items.indices.map { i in
                (items[i].id, open ? Tokens.Motion.stagger(i) : Tokens.Motion.gatherFactor * Tokens.Motion.stagger(n - 1 - i))
            })
        }
    }

    static func isSquare(_ row: [(id: String, area: Tokens.AreaKey, title: String)]) -> Bool { row.count == 4 }

    /// How far each row's pieces rise to sit folded in the title: from their place to the title's top + titleOffset
    /// (design_spec §5.6), measured from the group's top (title, then the inner padding, then the rows above).
    static func tops(_ rows: [[(id: String, area: Tokens.AreaKey, title: String)]]) -> [CGFloat] {
        let S = Tokens.Surfaces.self
        var y = S.groupTitle.size[1].pt + Tokens.Gap.Group.titleToInner + S.groupInner.padding[0], out: [CGFloat] = []
        for row in rows {
            out.append(y - Tokens.Motion.StackPieces.titleOffset)
            y += (isSquare(row) ? S.pieceSquare : S.piece).size[1].pt + S.groupInner.gap
        }
        return out
    }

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

    /// A piece's own content (its mark and name in its form), without its plate: drawn here and, as the pop's source
    /// content, fading out of the pop's plate.
    @ViewBuilder static func content(_ it: (id: String, area: Tokens.AreaKey, title: String), square: Bool) -> some View {
        let S = Tokens.Surfaces.self
        Group {
            if square {
                VStack(alignment: .leading, spacing: 0) {
                    MarkView(area: it.area, state: .open).popPart("mark")
                    Spacer(minLength: 0)
                    Text(verbatim: it.title).modifier(TextRoleModifier(role: Tokens.Text.rowTitle)).lineLimit(1).popPart("title")
                }
                .padding(Tokens.Gap.Group.innerToPiece)
                .frame(maxWidth: .infinity, minHeight: S.pieceSquare.size[1].pt, maxHeight: S.pieceSquare.size[1].pt, alignment: .topLeading)
            } else {
                HStack(spacing: 0) {
                    MarkView(area: it.area, state: .open).popPart("mark").frame(width: S.rowMark.size[0].pt)
                    Text(verbatim: it.title).modifier(TextRoleModifier(role: Tokens.Text.rowTitle)).lineLimit(1).popPart("title")
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, minHeight: S.piece.size[1].pt, maxHeight: S.piece.size[1].pt)
            }
        }
        .foregroundStyle(S.piece.text!.resolve(Tokens.areaColor(it.area)).color)
    }

    private func piece(_ it: (id: String, area: Tokens.AreaKey, title: String), square: Bool) -> some View {
        let S = Tokens.Surfaces.self, a = Tokens.areaColor(it.area)
        let content = Self.content(it, square: square)
        return content
            .background(Plate(surface: square ? S.pieceSquare : S.piece, area: a))
            .popSource(it.id)
            .opacity(it.id == popSource ? 0 : 1)
            .modifier(Landing(id: it.id, corners: (square ? S.pieceSquare : S.piece).corners ?? .square)).environment(\.placedArea, a)
            .id(it.id)
            .pressTap { onPiece(it.id) }
    }
}

/// A group's piece between folded in the title (0) and in its place (1), on its own `stack` spring (design_spec §5.6;
/// recorded group.open / group.close): it rises by `rise` into the title, scales about its centre from spreadScale (a
/// flight that left the title) or gatherScale (one that left its place; a flight turned mid-way keeps its own), and
/// its opacity is the progress. Logged with its drawn rect under the recording's key.
struct PieceSpread: ViewModifier {
    let driver: StaggerDriver
    let id: String
    let rise: CGFloat
    let key: String
    @State private var slot = OriginBox()
    @State private var size = SizeBox()

    func body(content: Content) -> some View {
        let P = Tokens.Motion.StackPieces.self, progress = driver.value(id), q = CGFloat(progress)
        let base = driver.origin(id) > 0.5 ? P.spreadScale : P.gatherScale
        let k = base + (1 - base) * q
        let dy = -rise * (1 - q)
        let w = size.s.width, h = size.s.height, o = slot.p
        MainActor.assumeIsolated {
            if MotionProbe.shared.active {
                MotionProbe.shared.log(key, CGRect(x: o.x + w * (1 - k) / 2, y: o.y + h * (1 - k) / 2 + dy, width: w * k, height: h * k),
                                       opacity: max(0, min(1, progress)))
            }
        }
        return content
            .scaleEffect(k)
            .offset(y: dy)
            .opacity(max(0, min(1, progress)))
            // Outside the transforms: the slot the layout gives (the drawn rect is computed from it above).
            .modifier(SlotProbe(slot: slot, size: size))
    }
}

/// Keeps a view's layout frame in `motionSpace` (motion runs only).
private struct SlotProbe: ViewModifier {
    let slot: OriginBox
    let size: SizeBox
    func body(content: Content) -> some View {
        if MotionProbe.enabled {
            content.onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named(motionSpace)) }) { slot.p = $0.origin; size.s = $0.size }
        } else {
            content
        }
    }
}

/// A size kept outside observation.
final class SizeBox { var s: CGSize = .zero }
