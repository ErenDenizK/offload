import SwiftUI

/// What a home row shows. Built from the core's state by the home (and, until the fixtures land, from the TEMP sample).
struct RowModel: Identifiable, Sendable {
    enum Form: Sendable { case open, passed, placed, quiet, done, dropped }
    let id: String
    let area: Tokens.AreaKey
    let title: String
    /// The facts after the area word ("Dönem projesi · bugün 3 saat"); empty for none.
    let facts: String
    let form: Form
    /// The time, "n gün" or "geçti" beside the leaf.
    var hour: String? = nil
    /// Weekday and day on the leaf; nil = no deadline, no leaf.
    var leaf: (weekday: String, day: String)? = nil
    /// "bitti" / "bıraktın" for the well forms.
    var note: String? = nil
    /// A mark other than the form's own (a share shows the share mark).
    var mark: MarkLook? = nil
    /// §93: how it joins its neighbours in a run (nil: joins nothing, always with relations off).
    var join: RowJoin? = nil
}

/// A thing on the home (design_spec §5.4): the plate of its form, the mark column, title, detail, and the leaf.
/// Every layer, colour and gap comes from `Tokens.Surfaces.row*` / `done*` / `dropped*`.
struct RowView: View {
    @Environment(\.world) private var world
    let row: RowModel
    /// False inside a pop card that draws the plate itself (a share with its band).
    var plated = true
    /// Another plate for this row's ground (the share attached under an open work).
    var platedWith: Surface? = nil
    #if DEBUG
    @State private var plateWidth: CGFloat = 0
    #endif

    private var parts: (plate: Surface, title: Surface, meta: Surface, area: Surface, mark: MarkLook) { Self.parts(row.form) }

    /// The plate a row of this form stands on (a morph starts or ends on it).
    nonisolated static func plate(_ form: RowModel.Form) -> Surface { parts(form).plate }

    nonisolated private static func parts(_ form: RowModel.Form) -> (plate: Surface, title: Surface, meta: Surface, area: Surface, mark: MarkLook) {
        let S = Tokens.Surfaces.self
        switch form {
        case .open: return (S.row, S.rowTitle, S.rowMeta, S.rowArea, .open)
        case .passed: return (S.rowPassed, S.rowPassedTitle, S.rowPassedMeta, S.rowPassedArea, .open)
        case .placed: return (S.rowPlaced, S.rowPlacedTitle, S.rowPlacedMeta, S.rowPlacedArea, .open)
        case .quiet: return (S.rowQuiet, S.rowQuietTitle, S.rowQuietMeta, S.rowQuietArea, .undated)
        case .done: return (S.done, S.doneTitle, S.doneNote, S.rowArea, .done)
        case .dropped: return (S.dropped, S.droppedTitle, S.droppedNote, S.rowArea, .dropped)
        }
    }

    var body: some View {
        let p = parts, a = world.marks[row.area], T = Tokens.Text.self, S = Tokens.Surfaces.self
        let well = row.form == .done || row.form == .dropped
        HStack(spacing: 0) {
            MarkView(area: row.area, state: row.mark ?? p.mark).popPart("mark")
                .frame(width: S.rowMark.size[0].pt)
                .frame(maxHeight: .infinity)
            VStack(alignment: .leading, spacing: Tokens.Gap.Row.titleToMeta) {
                Self.title(row, p.title, a, world).popPart("title").ink()
                if !well { detail(p, a).ink() }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let note = row.note, well {
                Text(verbatim: note).modifier(TextRoleModifier(role: T.rowMeta))
                    .foregroundStyle(world.resolve(p.meta.text!, area: a).color).ink()
            }
            if !well, let hour = row.hour {
                Text(verbatim: hour).modifier(TextRoleModifier(role: T.dueHour))
                    .foregroundStyle(world.resolve(S.leafHour.text!, area: a).color)
                    .popPart("hour").ink()
                    .padding(.trailing, row.leaf == nil ? 0 : Tokens.Gap.Row.hourToLeaf)
            }
            if !well, let leaf = row.leaf { LeafView(area: row.area, weekday: leaf.weekday, day: leaf.day).popPart("leaf").ink() }
        }
        .padding(EdgeInsets(top: S.rowBody.padding[0], leading: 0, bottom: S.rowBody.padding[2], trailing: S.rowBody.padding[1]))
        // The forms' measured heights (two-line plate, the well); the change runs on `settle` frame by frame.
        .modifier(AnimatedHeight(height: (well ? S.done : S.row).size[1].pt, key: "[data-k=\"\(row.id)\"]"))
        .background(Plate(surface: (platedWith ?? p.plate).joined(row.join), area: a).opacity(plated ? 1 : 0))
        // The whole plate takes the tap: a quiet row has no ground (only an inset line), so without this only its
        // text and mark were hit (the "Staj maili" pop that did not open).
        .contentShape((p.plate.joined(row.join).corners ?? .square).shape)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("row.plate")   // UI tests: every row on the home is one width
        #if DEBUG
        // The laid-out plate width for the UI tests (the combined element's frame is not the plate's: a work's share
        // reports the union with its work).
        .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { plateWidth = $0 }
        .accessibilityValue(Text(verbatim: [row.join?.spoken, "w=\(Int(plateWidth.rounded()))", row.join?.code, row.join == nil ? nil : "form=\(row.form)"].compactMap { $0 }.joined(separator: " ")))
        #else
        .accessibilityValue(Text(verbatim: row.join?.spoken ?? ""))
        #endif
    }

    /// One of the parts a pop carries as one element from its source (popPart): drawn in the row's own style.
    @ViewBuilder static func sharedPart(_ key: String, _ row: RowModel, leafForm: Double? = nil, in world: World) -> some View {
        let p = parts(row.form), a = world.marks[row.area]
        switch key {
        case "mark": MarkView(area: row.area, state: row.mark ?? p.mark)
        case "title": title(row, p.title, a, world)
        case "hour": if let h = row.hour {
            Text(verbatim: h).modifier(TextRoleModifier(role: Tokens.Text.dueHour))
                .foregroundStyle(world.resolve(Tokens.Surfaces.leafHour.text!, area: a).color)
        }
        case "leaf": if let l = row.leaf { LeafView(area: row.area, weekday: l.weekday, day: l.day, form: leafForm) }
        case "area":
            Text(verbatim: Words.area(row.area)).font(Tokens.Text.rowArea.font)
                .foregroundStyle(world.resolve(p.area.text!, area: a).color)
                .modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
        default: EmptyView()
        }
    }

    private static func title(_ row: RowModel, _ s: Surface, _ a: RGBA, _ world: World) -> some View {
        Text(verbatim: row.title)
            .modifier(TextRoleModifier(role: Tokens.Text.rowTitle))
            .foregroundStyle(world.resolve(s.text!, area: a).color)
            .strikethrough(s.strike != nil, color: s.strike.map { world.resolve($0.paint, area: a).color })
            .lineLimit(1)
    }

    private func detail(_ p: (plate: Surface, title: Surface, meta: Surface, area: Surface, mark: MarkLook), _ a: RGBA) -> some View {
        let areaWord = Text(verbatim: Words.area(row.area))
            .font(Tokens.Text.rowArea.font)
            .foregroundStyle(world.resolve(p.area.text!, area: a).color)
        let rest = row.facts.isEmpty ? Text(verbatim: "") : Text(verbatim: " · " + row.facts)
            .foregroundStyle(world.resolve(p.meta.text!, area: a).color)
        // The area word is its own element (a pop carries it from a strip card's "Okul", D59 #14); the facts after
        // it truncate, the area word does not.
        return HStack(alignment: .firstTextBaseline, spacing: 0) {
            areaWord.fixedSize().popPart("area")
            rest.lineLimit(1)
        }
        .modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
    }
}
