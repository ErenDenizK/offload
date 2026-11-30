import SwiftUI
import QuartzCore
import UIKit

/// Steps a `SpringChannel` once per display frame (CADisplayLink, up to 120 Hz) until it rests, for the drivers
/// SwiftUI does not animate for us (the strip's shared position, the pop's progress). Retargeting keeps value and
/// velocity, as the prototype's channels do.
@MainActor @Observable
final class SpringDriver {
    private(set) var channel: SpringChannel
    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var last: CFTimeInterval = 0
    @ObservationIgnored private var proxy: Proxy?
    /// The first step after rest is at most one 60 Hz frame (core.js popDrive and FX `fresh`): a busy first frame
    /// never makes the motion leap.
    @ObservationIgnored private var fresh = false
    /// Reduce Motion: units per second of the linear move that stands in for the spring.
    @ObservationIgnored private var reducedRate = 0.0
    /// Called on every frame with the new value (the motion probe hooks in here).
    @ObservationIgnored var onFrame: ((Double) -> Void)?

    /// Set by the Gallery's motion runs (`-gallery motion.<id>`; `-motionWall` keeps the real frame time).
    nonisolated(unsafe) static var fixedStep = false

    init(_ spring: Spring, value: Double) { channel = SpringChannel(spring, value: value) }

    var value: Double { channel.value }
    var target: Double { channel.target }
    var velocity: Double { channel.velocity }

    /// Moves to `target` on the spring from where it is; `velocity` (units/s) overrides the current one when given.
    /// With Reduce Motion on, the move is a short linear one (Tokens.Motion.reducedMotionFade), as Anim.spring's.
    func go(to target: Double, velocity: Double? = nil) {
        reducedRate = abs(target - channel.value) / Tokens.Motion.reducedMotionFade
        channel.target = target
        if let velocity { channel.velocity = velocity }
        startLink()
    }

    /// Holds the value (a finger on it): no motion until the next `go`.
    func hold(at value: Double) {
        stopLink()
        channel.value = value; channel.target = value; channel.velocity = 0
    }

    private func startLink() {
        guard link == nil else { return }
        let p = Proxy(); p.driver = self; proxy = p
        let l = CADisplayLink(target: p, selector: #selector(Proxy.tick(_:)))
        l.preferredFrameRateRange = SpringDriver.fixedStep ? CAFrameRateRange(minimum: 60, maximum: 60, preferred: 60)
            : CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        last = CACurrentMediaTime(); fresh = true
        l.add(to: .main, forMode: .common)
        link = l
    }

    private func stopLink() { link?.invalidate(); link = nil; proxy = nil }

    fileprivate func tick(_ l: CADisplayLink) {
        let now = l.targetTimestamp
        // Debug `-slowMotion k`: the driver's time runs k times slower (the same curve, stretched).
        var dt = min(fresh ? 1.0 / 60 : 0.034, max(0, now - last)) / Anim.timeScale
        // Debug motion runs: one 60 Hz frame per tick, whatever the (loaded) simulator's frame time, so the probe
        // samples the curve at exactly the recordings' frame times.
        if SpringDriver.fixedStep { dt = 1.0 / 60 }
        fresh = false
        if UIAccessibility.isReduceMotionEnabled {
            let d = channel.target - channel.value, s = min(abs(d), reducedRate * dt)
            channel.value += d < 0 ? -s : s; channel.velocity = 0
        } else {
            channel.step(dt)
        }
        last = now
        MotionProbe.shared.tick(now, dt: dt)
        // Snap first, then report: the last report is the resting value, so "done" checks always see it.
        if channel.isResting() { channel.value = channel.target; channel.velocity = 0; stopLink() }
        onFrame?(channel.value)
    }

    @MainActor private final class Proxy: NSObject {
        weak var driver: SpringDriver?
        @objc func tick(_ l: CADisplayLink) { driver?.tick(l) }
    }
}

