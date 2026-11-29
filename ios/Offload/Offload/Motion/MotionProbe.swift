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
    var active: Bool { id != nil }

    func start(_ id: String) {
        #if DEBUG
        self.id = id; t0 = CACurrentMediaTime(); samples = []
        #endif
    }

    func log(_ key: String, _ r: CGRect) {
        #if DEBUG
        guard active else { return }
        samples.append(["t": (CACurrentMediaTime() - t0) * 1000, "k": key,
                        "x": r.minX, "y": r.minY, "w": r.width, "h": r.height])
        #endif
    }

    func finish() {
        #if DEBUG
        guard let id else { return }
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("motion_\(id).json")
        if let d = try? JSONSerialization.data(withJSONObject: ["id": id, "samples": samples]) { try? d.write(to: url) }
        self.id = nil
        #endif
    }
}

/// The coordinate space the probe measures in (the Gallery canvas; the prototype's 390 × 780 frame).
let motionSpace = "motionCanvas"

extension View {
    /// Logs this view's frame on every layout change while a probe runs.
    func motionProbe(_ key: String) -> some View {
        onGeometryChange(for: CGRect.self, of: { $0.frame(in: .named(motionSpace)) }) { r in
            MainActor.assumeIsolated { MotionProbe.shared.log(key, r) }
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
