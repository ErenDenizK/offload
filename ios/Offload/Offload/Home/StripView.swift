import SwiftUI
import OffloadCore

/// The deadline strip and its day bar, one plate (design_spec §5.3). One shared position (in cards) drives the
/// cards, the bar's window and the bar's offset. Drag either: 6 pt slop, rubber band past the ends, release →
/// round(pos + v × momentum) on the `stack` spring with the velocity kept. A day with a deadline slides the strip
/// to it; a tap on a card opens it; a drag never opens.
struct StripView: View {
    @Environment(\.picking) private var picking
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.world) private var world
    let items: [StripItem]
    let barDays: [Day]
    let today: Day
    /// The shared position the owner asks for (cards); a change slides there on `stack`, velocity kept.
    var position: Double = 0
    var onOpen: (String) -> Void = { _ in }
    var popSource: String? = nil
    var popSkin: Double = 1
    /// The label or the "Hepsi" card: the deadline overview.
    var onAll: () -> Void = {}
    /// Where the strip is going to rest (cards), each time it is sent there: the overview's copy of the box starts there.
    var onPosition: ((Double) -> Void)? = nil
    /// Non-nil: only the box's content at this width, without its plate, keys, probes or gestures (the source copy the
    /// overview's plate carries as it leaves, core.js popDrive `d.clone`).
    var cloneWidth: CGFloat? = nil
    private var clone: Bool { cloneWidth != nil }

    @State private var driver: SpringDriver
    /// The card width for this strip's track (cardLayout), set by the cards' geometry.
    @State private var card: CGFloat = Tokens.Hit.stripCard.width
    @State private var dragStart: Double?
    @Environment(\.tour) private var tour
    @State private var samples: [(t: TimeInterval, pos: Double)] = []
    /// A scrub on the day bar: the bar's scroll when the hold began (the days under the finger stay put while the bar
    /// scrolls) and the day under the finger.
    @State private var scrub: (shift: CGFloat, day: Int?)?
    /// A pan on the bar is running: the strip's own drag (whose area holds the bar) stands aside for it.
    @State private var barPan = false

    init(items: [StripItem], barDays: [Day], today: Day, position: Double = 0, onOpen: @escaping (String) -> Void = { _ in },
         popSource: String? = nil, popSkin: Double = 1, onAll: @escaping () -> Void = {},
         onPosition: ((Double) -> Void)? = nil, cloneWidth: CGFloat? = nil) {
        self.items = items; self.barDays = barDays; self.today = today; self.position = position; self.onOpen = onOpen
        self.popSource = popSource; self.popSkin = popSkin; self.onAll = onAll
        self.onPosition = onPosition; self.cloneWidth = cloneWidth
        _driver = State(initialValue: SpringDriver(Tokens.Motion.stack, value: position))
        if let w = cloneWidth { _card = State(initialValue: StripView.cardWidth(track: w - 2 * Tokens.Gap.Strip.boxToTrack)) }
    }

    private var maxPos: Double { Double(max(0, items.count - 1)) }
    private var pitch: CGFloat { card + Tokens.Gap.Strip.cardToCard }

    var body: some View {
        if let w = cloneWidth { boxContent.frame(width: w, alignment: .topLeading) } else { strip }
    }

    private var strip: some View {
        let S = Tokens.Surfaces.self, G = Tokens.Gap.Strip.self, T = Tokens.Text.self
        return VStack(alignment: .leading, spacing: G.labelToBox) {
            HStack(spacing: S.stripLabel.gap) {
                Text(String(localized: "strip.label")).modifier(TextRoleModifier(role: T.stripLabel))
                    .foregroundStyle(world.resolve(S.stripLabel.text!, area: world.palette.fg).color)
                Text(verbatim: "\(items.count)").modifier(TextRoleModifier(role: T.stripLabel))
                    .foregroundStyle(world.resolve(S.stripLabelCount.text!, area: world.palette.fg).color)
            }
            .padding(.horizontal, S.stripLabel.padding[1])
            .frame(height: S.stripLabel.size[1].pt)
            // Access A3: the touch and VoiceOver area reaches 44 pt; the layout keeps the label's own height.
            .padding(.vertical, Self.labelReach)
            .contentShape(Rectangle())
            .pressTap(enabled: !items.isEmpty) { onAll() }   // 4.2: no press when there is nothing to open
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("strip.label")   // UI tests: opens the overview
            .padding(.vertical, -Self.labelReach)
            if items.isEmpty {
                Text(String(localized: "strip.none")).modifier(TextRoleModifier(role: T.rowMeta))
                    .foregroundStyle(world.resolve(S.stripNone.text!, area: world.palette.fg).color)
                    .frame(height: S.stripNone.size[1].pt)
            } else {
                box
            }
        }
        .padding(.horizontal, Tokens.Space.gutter)
    }

    private var boxContent: some View {
        let S = Tokens.Surfaces.self, G = Tokens.Gap.Strip.self
        return VStack(alignment: .leading, spacing: G.viewToBar) {
            // The cards span the whole box (the next card peeks at its edge) and are clipped there; the track starts
            // at the box's side inset.
            cards.frame(height: Tokens.Hit.stripCard.height).clipped()
                .padding(.bottom, S.stripView.padding[2])
            bar.frame(height: S.stripBar.size[1].pt)
                .padding(.horizontal, G.boxToTrack)
        }
        .padding(.top, G.boxToView)
        .padding(.bottom, G.barToBoxEnd)
    }

    private var box: some View {
        boxContent
        .background(Plate(surface: Tokens.Surfaces.stripBox))
        .popSource("dl:box")   // the overview grows out of the strip's plate
        .contentShape(Rectangle())
        .gesture(drag)
        .onChange(of: position) { slide(to: position, velocity: StripView.nextVelocity.map { $0 / Double(pitch) }); StripView.nextVelocity = nil }
        .onChange(of: tour?.focus) { reveal(tour?.focus) }
    }

    // MARK: Cards

    private var cards: some View {
        GeometryReader { geo in
            let w = geo.size.width - 2 * Tokens.Gap.Strip.boxToTrack   // the track
            let _ = DispatchQueue.main.async { let c = StripView.cardWidth(track: w); if abs(c - card) > 0.01 { card = c } }
            ZStack(alignment: .topLeading) {
                ForEach(Array(items.enumerated()), id: \.element.id) { i, it in
                    let x = (CGFloat(i) - CGFloat(driver.value)) * pitch
                    let over = max(0, x + card - w)
                    let o = min(1, over / (0.6 * pitch))
                    Group {
                        if clone { cardView(it).environment(\.typeScaleCap, 1.15) }
                        else {
                            cardView(it)
                                .environment(\.typeScaleCap, 1.15)   // a card is read as a shape beyond 1.15
                                .motionProbe("[data-k=\"dl:\(it.id)\"]")
                                .popSource("dl:" + it.id)
                                .accessibilityElement(children: .combine)   // access A3: one card, one element
                                .accessibilityIdentifier("strip.card")   // UI tests: a deadline card
                                .modifier(Landing(id: it.id, corners: Tokens.Surfaces.stripCard.corners ?? .square)).environment(\.placedArea, world.marks[it.area])
                        }
                    }
                        .id("dl:" + it.id)
                        .opacity("dl:" + it.id == popSource ? popSkin : 1)
                        .scaleEffect(1 - Tokens.Motion.Strip.peekScale * o)
                        .colorMultiply(Color(.sRGB, white: 1 - Tokens.Motion.Strip.peekDim * o, opacity: 1))   // CSS brightness()
                        .offset(x: x)
                        .pressTap { onOpen(it.id) }
                }
                endCard.offset(x: (CGFloat(items.count) - CGFloat(driver.value)) * pitch).pressTap(onAll)
            }
            .offset(x: Tokens.Gap.Strip.boxToTrack)
        }
    }

    private func cardView(_ it: StripItem) -> some View { StripCard(item: it, width: card) }

    private var endCard: some View {
        let S = Tokens.Surfaces.self
        return VStack(alignment: .leading, spacing: 0) {
            Text(String(localized: "strip.all")).modifier(TextRoleModifier(role: Tokens.Text.stripName))
                .foregroundStyle(world.resolve(S.stripName.text!, area: world.palette.fg).color)
            Spacer(minLength: 0)
            Text(String(localized: "strip.all.count \(items.count) \(Words.spelled(items.count))")).modifier(TextRoleModifier(role: Tokens.Text.rowMeta))
                .foregroundStyle(world.resolve(S.stripMoreArea.text!, area: world.palette.fg).color)
        }
            .padding(EdgeInsets(top: S.stripMore.padding[0], leading: S.stripMore.padding[3], bottom: S.stripMore.padding[2], trailing: S.stripMore.padding[1]))
            .frame(width: card, height: Tokens.Hit.stripCard.height, alignment: .topLeading)
            .background(Plate(surface: S.stripMore))
    }

    // MARK: Day bar

    /// The window spans the days of the two visible cards, piecewise-linear in the position.
    private func windowSpan(_ dayW: CGFloat) -> (x: CGFloat, w: CGFloat) {
        func dayIndex(_ k: Double) -> CGFloat {
            let i = max(0, min(Double(items.count - 1), k))
            let lo = Int(i.rounded(.down)), hi = min(items.count - 1, lo + 1), f = CGFloat(i - Double(lo))
            let a = CGFloat(today.days(until: items[lo].day)), b = CGFloat(today.days(until: items[hi].day))
            return a + (b - a) * f
        }
        // Its edges stay on whole days, rounded outward: between two cards (a drag held, a slide) a fractional edge cut
        // a day's name in half, which read as the dates spilling out of the window until release (T85 #7). At rest
        // the positions are whole, so nothing changes there; the steps run on the strip's spring (`bar`).
        let first = dayIndex(driver.value).rounded(.down), last = dayIndex(driver.value + 1).rounded(.up)
        return (first * dayW, (last - first + 1) * dayW)
    }

    private var bar: some View {
        let S = Tokens.Surfaces.self, T = Tokens.Text.self
        return GeometryReader { geo in
            let dayW = geo.size.width / CGFloat(Tokens.Motion.Strip.barDays)
            let span = windowSpan(dayW)
            // The bar scrolls when the window passes the visible days.
            let shift = max(0, span.x + span.w - geo.size.width)
            ZStack(alignment: .topLeading) {
                Plate(surface: S.stripWindow).frame(width: span.w, height: geo.size.height).offset(x: span.x - shift)
                    .animation(Anim.spring(Tokens.Motion.stack), value: span.x)
                    .animation(Anim.spring(Tokens.Motion.stack), value: span.w)
                HStack(spacing: 0) {
                    ForEach(Array(barDays.enumerated()), id: \.offset) { i, d in
                        let inWindow = CGFloat(i) * dayW >= span.x - 0.5 && CGFloat(i + 1) * dayW <= span.x + span.w + 0.5
                        let due = items.first { $0.day == d }
                        VStack(spacing: S.stripDay.gap) {
                            Text(verbatim: i == 0 ? String(localized: "strip.bar.today") : Words.weekdayShort(d))
                                .modifier(TextRoleModifier(role: T.stripDay))
                                .foregroundStyle(world.resolve((inWindow ? S.stripDayIn : S.stripDay).text!, area: world.palette.fg).color)
                            Plate(surface: S.stripDot, area: world.marks[due?.area ?? .okul])
                                .frame(width: S.stripDot.size[0].pt, height: S.stripDot.size[1].pt)
                                .opacity(due == nil ? 0 : 1)
                        }
                        .padding(.top, S.stripDay.padding[0])
                        .frame(width: dayW, height: geo.size.height, alignment: .top)
                        .contentShape(Rectangle())
                        // 4.1: a day with a deadline takes the common press (no squash: the bar is one surface); others none.
                        .pressTap(scale: 1, enabled: due != nil) { if let k = items.firstIndex(where: { $0.day == d }) { slide(to: Double(k), velocity: driver.velocity) } }
                    }
                }
                .offset(x: -shift)
                .animation(Anim.spring(Tokens.Motion.stack), value: shift)
            }
            .contentShape(Rectangle())
            .gesture(scrubGesture(dayW: dayW, shift: shift))
        }
        .clipShape(RoundedRectangle(cornerRadius: Tokens.Radius.stripBar))
        .environment(\.typeScaleCap, 1)   // the day bar is read as a shape: its letters keep their size
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("strip.bar")   // UI tests: the scrub
        #if DEBUG
        .accessibilityValue(Text(verbatim: "\(Int(driver.target.rounded()))"))   // UI tests: the scrub (never read in Release)
        #endif
    }

    // MARK: Day bar scrub

    /// D70 #1 (Eren could not discover the hold): no hold. A drag on the bar that starts sideways scrubs at once,
    /// under the finger (HorizontalPan); one that starts up or down is left to the page; a tap still picks a day.
    /// Feeling: "I can sweep through my week with one finger." The window follows the day under the finger on the
    /// strip's `stack` spring (the cards follow with it), a selection haptic marks each day crossed, and release
    /// settles on the day under the finger (its first deadline from that day on, core.js `sc.dayTo`). The prototype's
    /// bar drag carries the days at once too (core.js barEl pointermove).
    private func scrubGesture(dayW: CGFloat, shift: CGFloat) -> HorizontalPan {
        var pan = HorizontalPan(changed: { location, _ in
            if scrub == nil { scrub = (shift, nil); barPan = true; dragStart = nil }
            guard let s = scrub else { return }
            let d = max(0, min(barDays.count - 1, Int(((location.x + s.shift) / dayW).rounded(.down))))
            guard d != s.day else { return }
            Feedback.shared.play(.selection)
            scrub = (s.shift, d)
            driver.go(to: position(atDay: Double(d)))
        }, ended: {
            barPan = false
            guard let s = scrub else { return }
            scrub = nil
            if let d = s.day { slide(to: Double(card(fromDay: d)), velocity: nil) }
        })
        pan.enabled = !picking   // while picking, the bar does not scrub (batch 2.4)
        return pan
    }

    /// The days from today to card i's day (the last card for anything past the end).
    private func dayOf(_ i: Int) -> Double {
        guard !items.isEmpty else { return 0 }
        return Double(today.days(until: items[max(0, min(items.count - 1, i))].day))
    }

    /// The strip position whose window starts at this day (core.js `posAt`, the inverse of the window's span).
    private func position(atDay day: Double) -> Double {
        let m = Int(maxPos)
        guard m > 0 else { return 0 }
        for i in 0..<m {
            let a = dayOf(i), b = dayOf(i + 1)
            if day <= b { return b > a ? Double(i) + max(0, min(1, (day - a) / (b - a))) : (day < a ? Double(i) : Double(i + 1)) }
        }
        return Double(m)
    }

    /// The first card due on this day or later (core.js `sc.dayTo`), the last card if none.
    private func card(fromDay d: Int) -> Int {
        items.firstIndex { today.days(until: $0.day) >= d } ?? max(0, items.count - 1)
    }

    // MARK: Motion

    /// The strip slides card by card under a sideways drag; a vertical one is the page's (HorizontalPan).
    private var drag: HorizontalPan {
        HorizontalPan(changed: { _, translation in
                guard !barPan else { return }
                if dragStart == nil { dragStart = driver.value; samples = [] }
                var p = dragStart! - Double(translation.width / pitch)
                if p < 0 { p *= Tokens.Motion.Strip.rubberBand } else if p > maxPos { p = maxPos + (p - maxPos) * Tokens.Motion.Strip.rubberBand }
                driver.hold(at: p)
                let now = Date.timeIntervalSinceReferenceDate
                samples.append((now, p)); samples.removeAll { now - $0.t > 0.09 }
            }, ended: {
                guard dragStart != nil else { return }
                var v = 0.0
                if let a = samples.first, let b = samples.last, b.t > a.t { v = (b.pos - a.pos) / (b.t - a.t) }
                dragStart = nil
                slide(to: (driver.value + v * Tokens.Motion.Strip.momentum).rounded(), velocity: v)
            }, enabled: !picking)   // the picker's sideways swipe is the world's (§65)
    }

    /// The tour visits a deadline card: if it is not on the visible track (the first two cards), the strip slides
    /// to it first on its own spring (stack), as a manual slide does.
    private func reveal(_ id: String?) {
        guard let id, let k = items.firstIndex(where: { $0.id == id }) else { return }
        let i = Double(k)
        if i < driver.value - 0.01 || i > driver.value + 1.01 { slide(to: i, velocity: nil) }
    }

    /// How far the strip label's touch area reaches above and below it, to 44 pt (access A3).
    static let labelReach = max(0, (Tokens.Hit.min - Tokens.Surfaces.stripLabel.size[1].pt) / 2)

    private func slide(to target: Double, velocity: Double?) {
        let t = max(0, min(maxPos, target))
        // Reduce Motion (access A7): the strip does not slide; it is at the card at once.
        if reduceMotion { driver.hold(at: t) } else { driver.go(to: t, velocity: velocity) }
        onPosition?(t)
    }

    /// Two cards and the prototype's peek on any width: the peek is what the 390 frame leaves of the track after two
    /// cards and their gaps; the card width flexes so the same peek shows (the day bar's window follows the cards).
    /// Debug motion runs only: the initial velocity (pt/s, along x) of the next programmatic slide, to reproduce a
    /// recording's start conditions (strip.slide: +140 pt/s, fitted from frames 0–2 with k and c fixed).
    nonisolated(unsafe) static var nextVelocity: Double?

    static func cardWidth(track: CGFloat) -> CGFloat {
        let G = Tokens.Gap.Strip.self, w = Tokens.Hit.stripCard.width
        let track390 = Tokens.Layout.frame.width - 2 * Tokens.Space.gutter - 2 * G.boxToTrack
        let peek = track390 - 2 * (w + G.cardToCard)
        return (track - 2 * G.cardToCard - peek) / 2
    }


}

/// One deadline card (design_spec §5.3); without its plate it is the content a pop carries out of the card.
struct StripCard: View {
    @Environment(\.world) private var world
    let item: StripItem
    let width: CGFloat
    var plated = true

    var body: some View {
        let S = Tokens.Surfaces.self, T = Tokens.Text.self, it = item, a = world.marks[it.area]
        VStack(alignment: .leading, spacing: S.stripCard.gap) {
            HStack(spacing: Tokens.Gap.Row.hourToLeaf) {
                LeafView(area: it.area, weekday: it.weekday, day: it.dayNumber, small: true).popPart("leaf")
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: it.due).modifier(TextRoleModifier(role: T.dueHour, lineHeight: S.stripLeafHour.size[1].pt))
                        .foregroundStyle(world.resolve(S.stripLeafHour.text!, area: a).color)
                        .popPart("hour")
                    Text(verbatim: Words.area(it.area)).modifier(TextRoleModifier(role: T.rowArea, lineHeight: S.stripLeafHour.size[1].pt))
                        .foregroundStyle(world.derive(.areaNameText, a).color)
                        .popPart("area")
                }
            }
            Text(verbatim: it.title).modifier(TextRoleModifier(role: T.stripName))
                .foregroundStyle(world.resolve(S.stripName.text!, area: a).color)
                .lineLimit(2)
                .popPart("title")
        }
        .padding(EdgeInsets(top: S.stripCard.padding[0], leading: S.stripCard.padding[3], bottom: S.stripCard.padding[2], trailing: S.stripCard.padding[1]))
        .frame(width: width, height: Tokens.Hit.stripCard.height, alignment: .topLeading)
        .background(Plate(surface: S.stripCard, area: a).opacity(plated ? 1 : 0))
    }
}
