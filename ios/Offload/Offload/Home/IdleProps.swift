import SwiftUI

/// §97: at rest on the home, now and then the bot takes out a prop (Eren, T130: "Bunlar idle'dayken de gelsin").
/// Feeling: the bot has a small life of its own while nothing is asked of it; it never asks for attention.
///
/// The first after about 25 s at rest; it stays about 10 s, then none for at least 90 s. The laptop most times, the
/// coffee sometimes. Put away at once on any touch, speech or movement on the screen; never during a turn, the tour,
/// the picker or the first run (the home says when it is at rest); none under Reduce Motion; on in debug builds with
/// the thinking props, off in release. `-idlePropsFast` shortens the waits for tests (2 s, 4 s, 6 s); `-idleProp
/// laptop|cup` picks the prop.
@MainActor final class IdleProps {
    static let shared = IdleProps()

    /// The prop out now (the resting bot draws it), until it has gone home.
    private(set) var wait: ThinkingWait?
    /// The text on the home (global coordinates) and the resting bot's frame there: a prop never covers text (lead, §97).
    var ink: [CGRect] = []
    var bot: CGRect = .zero
    private var resting = false, restSince: Date?, lastEnd: Date?, outAt: Date?, timer: Task<Void, Never>?

    static var first: Double { fast ? 2 : 25 }
    static var stay: Double { fast ? 4 : 10 }
    static var gap: Double { fast ? 6 : 90 }
    /// The laptop this share of the times, the coffee the rest.
    static let laptopShare = 0.7
    private static var fast: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-idlePropsFast")
        #else
        false
        #endif
    }
    static var enabled: Bool { ThinkingWait.enabled }

    /// The home's word: at rest now (nothing open, nothing moving, no turn, tour, picker or first run).
    func setResting(_ on: Bool, reduceMotion: Bool) {
        let on = on && !reduceMotion && Self.enabled
        guard on != resting else { return }
        resting = on
        if on { restSince = Date(); startTimer() } else { putAway(); restSince = nil; timer?.cancel(); timer = nil }
    }

    /// A touch or a movement on the home: the prop goes away at once, and the rest starts again.
    func poke() {
        guard resting else { return }
        putAway()
        restSince = Date()
    }

    private func putAway() {
        guard let w = wait, !w.answered else { return }
        w.answer(); lastEnd = Date(); outAt = nil
    }

    private func startTimer() {
        timer?.cancel()
        timer = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(0.25))
                self?.tick()
            }
        }
    }

    private func tick() {
        let now = Date()
        if let w = wait, w.finished { wait = nil }
        if let o = outAt, now.timeIntervalSince(o) >= Self.stay { putAway() }
        guard resting, wait == nil, let since = restSince, now.timeIntervalSince(since) >= Self.first else { return }
        if let e = lastEnd, now.timeIntervalSince(e) < Self.gap { return }
        // The chosen prop, else the other one where it has room; with no room for either, this moment is skipped.
        let first = Self.pick(), other: ThinkingWait.Prop = first == .laptop ? .cup : .laptop
        guard let prop = [first, other].first(where: fits) else {
            lastEnd = now
            #if DEBUG
            DevLog.shared.event("idle-prop-skip", ["ink": Double(ink.count)])
            #endif
            return
        }
        wait = ThinkingWait(reduceMotion: false, side: -1, idle: prop, place: ThinkingWait.placeHome)
        outAt = now
        #if DEBUG
        DevLog.shared.event("idle-prop", ["laptop": prop == .laptop ? 1 : 0, "ink": Double(ink.count), "botX": bot.midX, "botY": bot.midY])
        #endif
    }

    /// The prop's landed box on the screen, a little grown, touches no text.
    private func fits(_ p: ThinkingWait.Prop) -> Bool {
        guard bot.width > 0 else { return false }
        let d = BotView.diameter, k = d / 100, b = ThinkingWait.reach(p, place: ThinkingWait.placeHome, side: -1)
        let r = CGRect(x: bot.midX - d / 2 + b.minX * k, y: bot.midY - d / 2 + b.minY * k, width: b.width * k, height: b.height * k)
            .insetBy(dx: -Self.inkMargin, dy: -Self.inkMargin)
        return !ink.contains { $0.intersects(r) }
    }
    static let inkMargin: CGFloat = 4

    private static func pick() -> ThinkingWait.Prop {
        #if DEBUG
        let a = ProcessInfo.processInfo.arguments
        if let i = a.firstIndex(of: "-idleProp"), i + 1 < a.count { return a[i + 1] == "cup" ? .cup : .laptop }
        #endif
        return Double.random(in: 0..<1) < laptopShare ? .laptop : .cup
    }
}


/// Text on the home reports its frame, so an idle prop is never put over it (only while idle props are on).
struct InkKey: PreferenceKey {
    static let defaultValue: [CGRect] = []
    static func reduce(value: inout [CGRect], nextValue: () -> [CGRect]) { value += nextValue() }
}

private struct InkTag: ViewModifier {
    func body(content: Content) -> some View {
        if IdleProps.enabled {
            content.background(GeometryReader { g in Color.clear.preference(key: InkKey.self, value: [g.frame(in: .global)]) })
        } else {
            content
        }
    }
}

extension View {
    /// Text an idle prop must not cover (§97).
    func ink() -> some View { modifier(InkTag()) }
}
