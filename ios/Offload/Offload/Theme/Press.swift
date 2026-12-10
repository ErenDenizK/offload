import SwiftUI

/// Every tappable thing answers at touch-down (design_spec §5: "every tappable presses to scale ≈ .97 on `press`"):
/// it squashes on the press spring and gives the lightest haptic, before the tap's result. A finger that moves more
/// than `slop` releases it (a scroll is not a press). Reduce Motion: no squash, the haptic stays.
struct PressTap: ViewModifier {
    let action: () -> Void
    var scale: Double = Tokens.Press.scale
    /// A long press, only where the spec has one (the bot → Settings, TEMP).
    var hold: (() -> Void)? = nil
    /// False: no squash, no haptic, no action (batch 2.4). Also off while the world picker is open: nothing on the
    /// home answers a tap then (the picker's own bar is outside that environment).
    var enabled = true
    static let holdDuration: Double = 0.5
    /// The prototype releases a press after 8 px of movement (pointermove > 8).
    static let slop: CGFloat = 8
    @State private var pressed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.picking) private var picking
    private var live: Bool { enabled && !picking }

    func body(content: Content) -> some View {
        content
            .environment(\.pressing, pressed && !reduceMotion)
            .scaleEffect(pressed && !reduceMotion ? scale : 1)
            .animation(Anim.spring(Tokens.Motion.press), value: pressed)
            .onTapGesture { if live { action() } }
            .onLongPressGesture(minimumDuration: hold == nil ? .infinity : Self.holdDuration, maximumDistance: Self.slop,
                                perform: {
                                    guard live, let hold else { return }
                                    Feedback.shared.play(.selection)   // 4.5: one haptic at the mark
                                    hold()
                                }) { down in
                guard live || !down else { return }
                // TEMP haptic at touch-down: the spec's contact moments have none for a plain press; the lightest
                // (selection) until the lead names one.
                if down && !pressed { Feedback.shared.play(.selection) }
                pressed = down
            }
            .accessibilityAddTraits(.isButton)
    }
}

extension View {
    func pressTap(scale: Double = Tokens.Press.scale, hold: (() -> Void)? = nil, enabled: Bool = true, _ action: @escaping () -> Void) -> some View {
        modifier(PressTap(action: action, scale: scale, hold: hold, enabled: enabled))
    }
}

private struct PressingKey: EnvironmentKey { static let defaultValue = false }
extension EnvironmentValues {
    /// True inside a PressTap while the finger is down (a mark squashes with it).
    var pressing: Bool { get { self[PressingKey.self] } set { self[PressingKey.self] = newValue } }
}
