import SwiftUI
import UIKit

/// Every spring in the app goes through here: with Reduce Motion on, a spring becomes a short fade
/// (Tokens.Motion.reducedMotionFade); otherwise it is the token spring itself.
enum Anim {
    static func spring(_ s: Spring) -> Animation {
        UIAccessibility.isReduceMotionEnabled ? .easeInOut(duration: Tokens.Motion.reducedMotionFade) : Tokens.Motion.animation(s)
    }
}
