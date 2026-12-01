import SwiftUI
import CoreHaptics
import AVFoundation

/// Contact moments (design_spec §8): one haptic and at most one sound each, never while the mic listens.
enum Contact: Sendable { case tick, whole, drop, listen, held, land, selection }

/// The sound rules of tokens.json → sound.rules, not yet emitted to Tokens.swift (asked of the lead): the one place
/// they are written.
enum SoundRules {
    static let minRepeat: TimeInterval = 0.25    // minRepeatMs 250
    static let duckDb: Float = 9                 // a new sound ducks the old one
    static let jitterDb: Float = 1.5, jitterPitch: Float = 0.03
    static let lateNightDb: Float = -6           // 23–05, and held → tick
    static let lateNight = 23..<29                // hours, wrapping past midnight (23–05)
}

/// Plays the contact moments: Core Haptics transients from `Tokens.Haptic`, the prototype's own WAVs.
@MainActor
final class Feedback {
    static let shared = Feedback()
    /// True while the microphone really listens: no sound, no haptic.
    var micListening = false

    private var engine: CHHapticEngine?
    private let selection = UISelectionFeedbackGenerator()
    private var players: [String: AVAudioPlayer] = [:]
    private var current: AVAudioPlayer?
    private var lastSound: Date = .distantPast

    private init() {
        if CHHapticEngine.capabilitiesForHardware().supportsHaptics {
            engine = try? CHHapticEngine()
            engine?.isAutoShutdownEnabled = true
            try? engine?.start()
        }
        for name in [Tokens.Sound.tick, Tokens.Sound.whole, Tokens.Sound.drop, Tokens.Sound.listen, Tokens.Sound.held] {
            if let url = Bundle.main.url(forResource: name, withExtension: "wav"), let p = try? AVAudioPlayer(contentsOf: url) {
                p.enableRate = true; p.prepareToPlay(); players[name] = p
            }
        }
    }

    /// Playback mixes with his own audio (a tick never stops his music): the ambient category, which also follows the
    /// silent switch. Speech takes the session for recording while it listens (AppleSpeechEngine) and gives it back
    /// here, so it is set again before every sound, and once more when the speech engine stops.
    static func ambientSession() {
        // Only when it is not ambient already (7 ms on the simulator for category + activation); a player activates an
        // inactive session itself.
        let s = AVAudioSession.sharedInstance()
        guard s.category != .ambient else { return }
        try? s.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? s.setActive(true, options: [])
    }

    func play(_ c: Contact, now: Date = Date()) {
        guard !micListening else { return }
        if SettingsKey.on(SettingsKey.haptics) { haptic(c) }
        if SettingsKey.on(SettingsKey.sounds) { sound(c, now: now) }
    }

    private func haptic(_ c: Contact) {
        let taps: [Tokens.Tap]
        switch c {
        case .tick: taps = Tokens.Haptic.tick
        case .whole: taps = Tokens.Haptic.whole
        case .drop: taps = Tokens.Haptic.drop
        case .listen: taps = Tokens.Haptic.listen
        case .held: taps = Tokens.Haptic.held
        case .land: taps = Tokens.Haptic.land
        case .selection: selection.selectionChanged(); return
        }
        guard let engine else { return }
        let events = taps.map { t in
            CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: t.intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: t.sharpness)], relativeTime: t.at)
        }
        if let pattern = try? CHHapticPattern(events: events, parameters: []), let player = try? engine.makePlayer(with: pattern) {
            try? player.start(atTime: CHHapticTimeImmediate)
        }
    }

    private func sound(_ c: Contact, now: Date) {
        let hour = Calendar.current.component(.hour, from: now)
        let night = hour >= SoundRules.lateNight.lowerBound || hour < SoundRules.lateNight.upperBound - 24
        var name: String
        switch c {
        case .tick: name = Tokens.Sound.tick
        case .whole: name = Tokens.Sound.whole
        case .drop: name = Tokens.Sound.drop
        case .listen: name = Tokens.Sound.listen
        case .held: name = night ? Tokens.Sound.tick : Tokens.Sound.held
        case .land, .selection: return
        }
        guard now.timeIntervalSince(lastSound) >= SoundRules.minRepeat, let p = players[name] else { return }
        Self.ambientSession()
        if let old = current, old.isPlaying { old.setVolume(old.volume * pow(10, -SoundRules.duckDb / 20), fadeDuration: 0.05) }
        let jitter = Float.random(in: -SoundRules.jitterDb...SoundRules.jitterDb) + (night ? SoundRules.lateNightDb : 0)
        p.volume = pow(10, jitter / 20)
        p.rate = 1 + Float.random(in: -SoundRules.jitterPitch...SoundRules.jitterPitch)
        p.currentTime = 0
        p.play()
        current = p; lastSound = now
    }
}
