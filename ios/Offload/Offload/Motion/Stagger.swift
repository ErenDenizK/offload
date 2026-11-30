import SwiftUI
import QuartzCore
import UIKit

/// The springs of a staggered set of pieces (a group's pieces, the day line's pieces), as the prototype runs them
/// (core.js FX.to with `delay`, `moving(el)`, placeDay / spread): each piece has its own progress on one token spring
/// (0 = one form, 1 = the other). When the target flips, a piece at rest waits its stagger, holding where it is; a
/// piece in flight, or still waiting for its start, turns at once from its value and velocity (a waiting start is
/// dropped). SwiftUI's own delayed animations cannot do this (a pending `.delay` still fires after a reversal, and an
/// in-flight one is added to, not turned), so the pieces are stepped here, once per display frame, on the wall clock
/// (a motion run logs them with the SwiftUI-animated parts around them).
@MainActor @Observable
final class StaggerDriver {
    private(set) var values: [String: Double] = [:]
    @ObservationIgnored private var channels: [String: SpringChannel] = [:]
    /// Pieces waiting for their start (media time); they hold their value until then.
    @ObservationIgnored private var starts: [String: CFTimeInterval] = [:]
    /// The target each piece last left rest for (a turned flight keeps it: a group piece's start scale).
    @ObservationIgnored private var origins: [String: Double] = [:]
    /// The value of a piece that has no channel yet (the form drawn first).
    @ObservationIgnored private var rest: Double?
    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var proxy: Proxy?
    @ObservationIgnored private var last: CFTimeInterval = 0
    @ObservationIgnored private var fresh = false
    @ObservationIgnored let spring: Spring

    init(_ spring: Spring) { self.spring = spring }

    /// The form drawn before any motion (0 or 1); set once, from the first body.
    func seed(_ value: Double) { if rest == nil { rest = value } }

    func value(_ key: String) -> Double { values[key] ?? channels[key]?.value ?? rest ?? 0 }
    func origin(_ key: String) -> Double { origins[key] ?? rest ?? 0 }

    /// Every piece to `target`, each after its own stagger (s, before Anim's time scale) if it rests.
    func go(to target: Double, delays: [(key: String, delay: Double)]) {
        let now = CACurrentMediaTime()
        for (key, delay) in delays {
            var ch = channels[key] ?? SpringChannel(spring, value: value(key))
            let moving = starts[key] != nil || !ch.isResting()
            ch.target = target
            channels[key] = ch
            if moving {
                starts[key] = nil
            } else {
                origins[key] = target
                starts[key] = delay > 0 && !UIAccessibility.isReduceMotionEnabled ? now + delay * Anim.timeScale : nil
            }
        }
        startLink()
    }

    private func startLink() {
        guard link == nil else { return }
        let p = Proxy(); p.driver = self; proxy = p
        let l = CADisplayLink(target: p, selector: #selector(Proxy.tick(_:)))
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        last = CACurrentMediaTime(); fresh = true
        l.add(to: .main, forMode: .common)
        link = l
    }

    private func tick(_ l: CADisplayLink) {
        let now = l.targetTimestamp
        // The first step after rest is at most one 60 Hz frame (FX `fresh`); a step is capped at 34 ms (FX.tick), both in
        // the spring's own time (`-slowMotion k` runs it k times slower: the wall time is scaled first, then capped).
        let dt = min(fresh ? 1.0 / 60 : 0.034, max(0, now - last) / Anim.timeScale), reduced = UIAccessibility.isReduceMotionEnabled
        fresh = false; last = now
        var busy = false, out = values
        for (key, var ch) in channels {
            var d = dt
            if let s = starts[key] {
                // A start inside this frame moves only for the part of the frame after it.
                if s >= now { busy = true; out[key] = ch.value; continue }
                d = min(dt, (now - s) / Anim.timeScale); starts[key] = nil
            }
            if ch.isResting() { ch.value = ch.target; ch.velocity = 0 }
            else if reduced {
                // Reduce Motion: a short linear move (Tokens.Motion.reducedMotionFade), as Anim.spring's fade.
                let r = ch.target - ch.value, s = min(abs(r), d / Tokens.Motion.reducedMotionFade)
                ch.value += r < 0 ? -s : s; ch.velocity = 0; busy = true
            } else {
                ch.step(d)
                if ch.isResting() { ch.value = ch.target; ch.velocity = 0 } else { busy = true }
            }
            channels[key] = ch; out[key] = ch.value
        }
        values = out
        if !busy { link?.invalidate(); link = nil; proxy = nil }
    }

    @MainActor private final class Proxy: NSObject {
        weak var driver: StaggerDriver?
        @objc func tick(_ l: CADisplayLink) { driver?.tick(l) }
    }
}
