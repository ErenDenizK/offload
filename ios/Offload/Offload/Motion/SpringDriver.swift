import SwiftUI
import QuartzCore

/// Steps a `SpringChannel` once per display frame (CADisplayLink, up to 120 Hz) until it rests, for the drivers
/// SwiftUI does not animate for us (the strip's shared position, the pop's progress). Retargeting keeps value and
/// velocity, as the prototype's channels do.
@MainActor @Observable
final class SpringDriver {
    private(set) var channel: SpringChannel
    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var last: CFTimeInterval = 0
    @ObservationIgnored private var proxy: Proxy?
    /// Called on every frame with the new value (the motion probe hooks in here).
    @ObservationIgnored var onFrame: ((Double) -> Void)?

    init(_ spring: Spring, value: Double) { channel = SpringChannel(spring, value: value) }

    var value: Double { channel.value }
    var target: Double { channel.target }
    var velocity: Double { channel.velocity }

    /// Moves to `target` on the spring from where it is; `velocity` (units/s) overrides the current one when given.
    func go(to target: Double, velocity: Double? = nil) {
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
        l.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        last = CACurrentMediaTime()
        l.add(to: .main, forMode: .common)
        link = l
    }

    private func stopLink() { link?.invalidate(); link = nil; proxy = nil }

    fileprivate func tick(_ l: CADisplayLink) {
        let now = l.targetTimestamp
        channel.step(now - last); last = now
        onFrame?(channel.value)
        if channel.isResting() { channel.value = channel.target; channel.velocity = 0; stopLink() }
    }

    @MainActor private final class Proxy: NSObject {
        weak var driver: SpringDriver?
        @objc func tick(_ l: CADisplayLink) { driver?.tick(l) }
    }
}

extension Tokens.Motion {
    /// Menu parts fade in at 20 + 26 i ms (design_spec §7). Not emitted to Tokens.swift yet (asked of the lead).
    static func menuPartDelay(_ i: Int) -> Double { (20 + 26 * Double(i)) / 1000 }
}
