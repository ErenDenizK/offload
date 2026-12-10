import SwiftUI
import UIKit

/// Every spring in the app goes through here: with Reduce Motion on, a spring becomes a short fade
/// (Tokens.Motion.reducedMotionFade); otherwise it is the token spring itself.
@MainActor enum Anim {
    static func spring(_ s: Spring) -> Animation {
        if UIAccessibility.isReduceMotionEnabled { return .easeInOut(duration: Tokens.Motion.reducedMotionFade) }
        #if DEBUG
        if slow != 1 { return .spring(Spring(mass: 1, stiffness: s.stiffness / (slow * slow), damping: s.damping / slow)) }
        #endif
        return Tokens.Motion.animation(s)
    }

    /// A token spring that starts `delay` s later (a stagger); the delay stretches with `-slowMotion` as the spring does.
    static func spring(_ s: Spring, delay: Double) -> Animation { spring(s).delay(delay * timeScale) }

    /// How many times slower motion runs (1 in release; `-slowMotion k` in debug builds).
    static var timeScale: Double {
        #if DEBUG
        return slow
        #else
        return 1
        #endif
    }

    #if DEBUG
    /// Debug only: `-slowMotion k` stretches every app spring k times in time (same shape), to inspect morphs.
    static let slow: Double = {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-slowMotion"), i + 1 < a.count, let k = Double(a[i + 1]), k > 0 else { return 1 }
        return k
    }()
    #endif
}
