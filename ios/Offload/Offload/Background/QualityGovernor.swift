import SwiftUI
import QuartzCore

/// The light's adaptive quality (core.js QUALITY + QualityRules): it starts at `start` (Q2), measures the app's frame
/// interval over `sampleFrames`, steps down one level when the mean is above `downAbove` ms and back up after
/// `upAfter` s below `upBelow` ms, never twice within `minStep` s. Q0 (still) is left to Low Power / Reduce Motion;
/// the governor moves between Q1 and the start level.
@MainActor @Observable
final class QualityGovernor {
    static let shared = QualityGovernor()
    private(set) var level = Tokens.Background.QualityRules.start

    /// Every step taken (seconds since start, new level, the mean frame ms that caused it): the perf runs report it.
    @ObservationIgnored private(set) var steps: [(t: Double, level: Int, meanMs: Double)] = []
    @ObservationIgnored private var started: CFTimeInterval = 0
    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var last: CFTimeInterval = 0
    @ObservationIgnored private var sum: Double = 0
    @ObservationIgnored private var count = 0
    @ObservationIgnored private var lastStep: CFTimeInterval = 0
    @ObservationIgnored private var calmSince: CFTimeInterval?
    private final class Proxy: NSObject { var tick: (CADisplayLink) -> Void = { _ in }; @objc func t(_ l: CADisplayLink) { tick(l) } }
    @ObservationIgnored private let proxy = Proxy()

    func start() {
        guard link == nil else { return }
        proxy.tick = { [weak self] l in MainActor.assumeIsolated { self?.frame(l.timestamp) } }
        let l = CADisplayLink(target: proxy, selector: #selector(Proxy.t(_:)))
        l.add(to: .main, forMode: .common)
        link = l
    }

    private func frame(_ t: CFTimeInterval) {
        defer { last = t }
        guard last > 0 else { return }
        sum += (t - last) * 1000; count += 1
        let Q = Tokens.Background.QualityRules.self
        guard count >= Q.sampleFrames else { return }
        let mean = sum / Double(count); sum = 0; count = 0
        if started == 0 { started = t }
        let before = level
        defer { if level != before { steps.append((t - started, level, mean)) } }
        let canStep = t - lastStep >= Q.minStep
        if mean > Q.downAbove {
            calmSince = nil
            if canStep && level > 1 { level -= 1; lastStep = t }
        } else if mean < Q.upBelow {
            if calmSince == nil { calmSince = t }
            if let c = calmSince, t - c >= Q.upAfter, canStep, level < Q.start { level += 1; lastStep = t; calmSince = nil }
        } else {
            calmSince = nil
        }
    }
}
