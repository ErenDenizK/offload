import SwiftUI
import UIKit

/// A pan that begins only when the finger starts sideways (its velocity at the start is more horizontal than
/// vertical), so a vertical drag that starts on the same view stays with the page's scroll. SwiftUI's DragGesture
/// inside a ScrollView took vertical drags too (D70 #1: the day bar scrubs at once, the page still scrolls).
struct HorizontalPan: UIGestureRecognizerRepresentable {
    var changed: (_ location: CGPoint, _ translation: CGSize) -> Void
    var ended: () -> Void
    /// Off while the world picker owns sideways drags (§65).
    var enabled = true

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let g = UIPanGestureRecognizer()
        g.delegate = context.coordinator
        g.isEnabled = enabled
        return g
    }

    func updateUIGestureRecognizer(_ g: UIPanGestureRecognizer, context: Context) { g.isEnabled = enabled }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func handleUIGestureRecognizerAction(_ g: UIPanGestureRecognizer, context: Context) {
        switch g.state {
        case .began, .changed:
            let t = g.translation(in: g.view)
            changed(context.converter.localLocation, CGSize(width: t.x, height: t.y))
        case .ended, .cancelled, .failed:
            ended()
        default: break
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
            guard let p = g as? UIPanGestureRecognizer else { return true }
            let v = p.velocity(in: p.view)
            return abs(v.x) > abs(v.y)
        }
        /// Alongside the SwiftUI gestures under it (a card's press tracking never ends by itself and would hold the pan
        /// back) and the page's vertical scroll (it moves only up and down; this pan only begins sideways).
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
    }
}
