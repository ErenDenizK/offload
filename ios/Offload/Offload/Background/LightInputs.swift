import Foundation
import os

/// What moves the light from outside (prototype core.js: `listening` → st.listenT, `thinking` → st.thinkT, the rig's
/// voice level, a settle impulse where something happened). Written from the main thread (the stage's phase, a
/// touch) and from the audio thread (the input level); the renderer reads it once per frame and eases toward it.
final class LightInputs: @unchecked Sendable {
    static let shared = LightInputs()

    struct Targets { var listen: Double = 0; var think: Double = 0; var level: Double = 0
                     var settleAt: SIMD2<Float>? = nil; var settleStart: Double = 0
                     /// The impulse's strength: a touch NativeChoices.Light.touchGain, an event Settle.gain.
                     var settleGain: Float = NativeChoices.Light.touchGain
                     /// How strongly listening and his voice swell the light (NativeChoices.Light.voiceStrength).
                     var voiceStrength: Double = NativeChoices.Light.voiceStrengthNow }
    private let lock = OSAllocatedUnfairLock(initialState: Targets())

    var targets: Targets { lock.withLock { $0 } }

    func set(listening: Bool, thinking: Bool) {
        lock.withLock { $0.listen = listening ? 1 : 0; $0.think = thinking ? 1 : 0; if !listening { $0.level = 0 } }
    }

    /// Settings › Geliştirici: the voice strength, stored and applied at once.
    func setVoiceStrength(_ k: Double) {
        UserDefaults.standard.set(k, forKey: NativeChoices.Light.voiceStrengthKey)
        lock.withLock { $0.voiceStrength = k }
    }

    #if DEBUG
    /// Debug `-lightListen <0…1>`: listening at a fixed voice level (the simulator has no microphone).
    func fake(level: Double) { lock.withLock { $0.listen = 1; $0.level = level } }
    #endif

    /// The microphone's level (0…1), from the audio tap. The renderer smooths it (NativeChoices.Light).
    func voice(_ v: Double) { lock.withLock { $0.level = max(0, min(1, v)) } }

    /// A soft gather of the light where he touched (point in view space, the view's size): Tokens.Background.Settle.
    func touch(at p: CGPoint, in size: CGSize, now: Double) { impulse(p, size, now, gain: NativeChoices.Light.touchGain) }

    /// The light gathers where something settled (prototype emit('settle' | 'land'), Tokens.Background.Settle.kinds:
    /// done, dropped, land, share, work), at the theme's full gain.
    func settle(at p: CGPoint, in size: CGSize, now: Double) { impulse(p, size, now, gain: Tokens.Background.Settle.gain) }

    private func impulse(_ p: CGPoint, _ size: CGSize, _ now: Double, gain: Float) {
        guard size.width > 0 else { return }
        let k = Float(Tokens.Background.Span.width / size.width)
        lock.withLock { $0.settleAt = [Float(p.x) * k, Float(p.y) * k]; $0.settleStart = now; $0.settleGain = gain }
    }

    /// dB of a buffer's RMS mapped to 0…1 over `NativeChoices.Light.voiceFloorDB` … +`voiceSpanDB`.
    static func level(rms: Float) -> Double {
        guard rms > 0 else { return 0 }
        let db = 20 * log10(Double(rms))
        return max(0, min(1, (db - NativeChoices.Light.voiceFloorDB) / NativeChoices.Light.voiceSpanDB))
    }
}
