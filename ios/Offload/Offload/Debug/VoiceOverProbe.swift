#if DEBUG
import UIKit

/// `-voProbe [seconds]`: prints what VoiceOver can reach, walked as VoiceOver walks it (accessibility elements, not
/// XCUI's automation tree, which also lists hidden and merged children). One line per element: VO|label|value|frame.
@MainActor
enum VoiceOverProbe {
    static func runIfAsked() {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-voProbe") else { return }
        let delay = i + 1 < a.count ? Double(a[i + 1]) ?? 5 : 5
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(delay))
            let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
            var out: [String] = []
            for w in windows where !w.isHidden { walk(w, &out, depth: 0) }
            print("VOPROBE-BEGIN \(out.count)")
            out.forEach { print($0) }
            print("VOPROBE-END")
        }
    }

    private static func walk(_ o: NSObject, _ out: inout [String], depth: Int) {
        guard depth < 80 else { return }
        if o.accessibilityElementsHidden { return }
        if let v = o as? UIView, v.isHidden || v.alpha == 0 { return }
        if o.isAccessibilityElement {
            let f = o.accessibilityFrame
            out.append("VO|\(o.accessibilityLabel ?? "")|\(o.accessibilityValue ?? "")|\(Int(f.minX)),\(Int(f.minY)),\(Int(f.width)),\(Int(f.height))")
            return
        }
        let kids: [NSObject]
        if let e = o.accessibilityElements as? [NSObject], !e.isEmpty { kids = e }
        else if o.accessibilityElementCount() > 0, o.accessibilityElementCount() != NSNotFound {
            kids = (0..<o.accessibilityElementCount()).compactMap { o.accessibilityElement(at: $0) as? NSObject }
        } else if let v = o as? UIView { kids = v.subviews }
        else { kids = [] }
        for k in kids { walk(k, &out, depth: depth + 1) }
    }
}
#endif
