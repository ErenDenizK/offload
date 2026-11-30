import SwiftUI

/// Debug motion log (docs/native_parity.md §4 "Motion"): per display frame, the tracked parts' frames in the
/// Gallery canvas's coordinates, timed from the trigger. Written to Documents/motion_<id>.json; the capture script
/// copies it out and ios/scripts/compare_motion.py compares it to design/reference/motion/<id>.json.
/// In release builds every call is a no-op.
@MainActor
final class MotionProbe {
    static let shared = MotionProbe()
    private var id: String?
    private var t0: CFTimeInterval = 0
    private var samples: [[String: Any]] = []
    /// Each part's last frame while no run is on (debug motion runs only), so a run starts from where things rest.
    private var latest: [String: [String: Any]] = [:]
    /// True only in a debug motion run (`-gallery motion.<id>`): elsewhere the probes measure nothing at all.
    static let enabled: Bool = {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains { $0.hasPrefix("motion.") }
        #else
        return false
        #endif
    }()
    /// The motion clock (ms): the sum of the frame steps the spring drivers took since the start (each capped at
    /// 34 ms, as the prototype's rAF loop caps it). A frame the loaded simulator drops then does not stretch the
    /// curve; nil until a driver ticks (SwiftUI's own animations run on the wall clock, `t`).
    private var motion: Double?
    private var lastTick: CFTimeInterval = 0
    var active: Bool { id != nil }

    /// The current display frame's target time: SwiftUI evaluates its animations for that time, so a sample is
    /// stamped with it rather than with the moment its body ran (which jitters by a few ms on a loaded simulator).
    private var frame: CFTimeInterval?
    private var link: CADisplayLink?
    private var frameDuration: CFTimeInterval = 1.0 / 60
    private final class Tick: NSObject {
        @objc func tick(_ l: CADisplayLink) {
            let t = l.targetTimestamp, d = l.targetTimestamp - l.timestamp
            MainActor.assumeIsolated { MotionProbe.shared.frame = t; if d > 0 { MotionProbe.shared.frameDuration = d } }
        }
    }

    /// The frame a sample belongs to: the latest display frame's target time, or, when SwiftUI is already preparing the
    /// next frame before this probe's own display-link callback ran (the order of the two varies), that next one.
    private var stamp: CFTimeInterval {
        let now = CACurrentMediaTime()
        guard let f = frame else { return now }
        return f >= now ? f : f + frameDuration * ((now - f) / frameDuration).rounded(.up)
    }

    func start(_ id: String) {
        #if DEBUG
        self.id = id; t0 = CACurrentMediaTime(); motion = nil; lastTick = 0; frame = nil
        // Every part as it rests at the trigger (its last frame before the run): the start of each curve.
        samples = latest.values.map { var e = $0; e["t"] = 0.0; e["m"] = 0.0; return e }
        if link == nil {
            let l = CADisplayLink(target: Tick(), selector: #selector(Tick.tick(_:)))
            l.add(to: .main, forMode: .common); link = l
        }
        #endif
    }

    /// A spring driver stepped `dt` s on the display frame `stamp` (several drivers on one frame count once).
    func tick(_ stamp: CFTimeInterval, dt: Double) {
        #if DEBUG
        guard active, stamp != lastTick else { return }
        lastTick = stamp; motion = (motion ?? 0) + dt * 1000
        #endif
    }

    /// One part's frame (in `motionSpace`) and, where it has them, its top and bottom corner radii and opacity, as the
    /// recordings name them (rt, rb, o).
    func log(_ key: String, _ r: CGRect, corners: Corners? = nil, opacity: Double? = nil) {
        #if DEBUG
        var e: [String: Any] = ["t": (stamp - t0) * 1000, "k": key,
                                "x": r.minX, "y": r.minY, "w": r.width, "h": r.height]
        if let motion { e["m"] = motion }
        if let corners { e["rt"] = corners.topLeft; e["rb"] = corners.bottomLeft }
        if let opacity { e["o"] = opacity }
        guard active else { if Self.enabled { latest[key] = e }; return }
        samples.append(e)
        #endif
    }

    #if DEBUG
    /// Debug: `-probeRun motion.<id>` probes the next pop outcome in the app (not the Gallery) for `-probeFor` s
    /// (default 3), written as Documents/motion_<id>.json. Frames are in the window's coordinates.
    static func appRun() {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-probeRun"), i + 1 < a.count, !shared.active else { return }
        let id = String(a[i + 1].dropFirst("motion.".count))
        let s = a.firstIndex(of: "-probeFor").flatMap { $0 + 1 < a.count ? Double(a[$0 + 1]) : nil } ?? 3
        shared.start(id)
        Task { @MainActor in try? await Task.sleep(for: .seconds(s * Anim.timeScale)); shared.finish() }
    }
    #endif

    func finish() {
        #if DEBUG
        guard let id else { return }
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("motion_\(id).json")
        // `slow`: the run's -slowMotion factor; the comparison divides wall times by it (the motion clock is unscaled).
        if let d = try? JSONSerialization.data(withJSONObject: ["id": id, "slow": Anim.timeScale, "samples": samples]) { try? d.write(to: url) }
        self.id = nil; link?.invalidate(); link = nil
        #endif
    }
}

/// The coordinate space the probe measures in (the Gallery canvas; the prototype's 390 × 780 frame).
let motionSpace = "motionCanvas"

extension View {
    /// Logs this view's frame on every layout change in a motion run (nothing is observed otherwise).
    @ViewBuilder func motionProbe(_ key: String) -> some View {
        if MotionProbe.enabled {
            onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named(motionSpace)) }) { r in
                MainActor.assumeIsolated { MotionProbe.shared.log(key, r) }
            }
        } else {
            self
        }
    }

    /// Keeps a view's origin in `motionSpace` for a probe that logs from inside it (motion runs only).
    @ViewBuilder func motionOrigin(_ box: OriginBox) -> some View {
        if MotionProbe.enabled {
            onGeometryChange(for: CGPoint.self, of: { $0.frame(in: .named(motionSpace)).origin }) { box.p = $0 }
        } else {
            self
        }
    }
}

/// A height that animates frame by frame through `animatableData`, so a spring's in-between values are both drawn
/// and logged (SwiftUI's own layout jumps to the end of an animation; only presentation moves).
struct AnimatedHeight: ViewModifier, @preconcurrency Animatable {
    var height: CGFloat
    let key: String?
    /// A part of the height that changes at once (not animated), as the prototype's label row does.
    var instant: CGFloat = 0
    var animatableData: CGFloat {
        get { height }
        set { height = newValue }
    }
    func body(content: Content) -> some View {
        if let key { MainActor.assumeIsolated { MotionProbe.shared.log(key, CGRect(x: 0, y: 0, width: 0, height: height + instant)) } }
        return content.frame(height: height + instant)
    }
}
