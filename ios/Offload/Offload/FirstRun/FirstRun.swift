import Foundation
import AVFoundation
import Speech
import OffloadKit

/// The first run's place (docs/handoff/first_run_native.md §4): one stored value. `intro` covers asleep, waking and
/// the show; step 9 (the first tour) has no value of its own and writes `done` when it ends.
enum FirstRunStep: String, CaseIterable, Sendable {
    case intro, name, world, voice, firstThing, key, done
}

extension NativeChoices {
    /// The first run's timings and switches (brief §2 and §7).
    enum FirstRun {
        /// Step 8 exists only while the app talks to Claude with his own key (relay: false).
        static var asksForKey: Bool {
            #if DEBUG
            if UserDefaults.standard.object(forKey: "firstRunKeyStep") != nil { return UserDefaults.standard.bool(forKey: "firstRunKeyStep") }
            #endif
            return true
        }
        /// Step 2: the word holds this long before the show.
        static let helloHold = 1.8
        /// Step 3: the show's four beats, about 7 s in all.
        static let showBeat = 1.75
        /// Every this many seconds without a touch the sleeping bot takes one deeper breath (§7.1).
        static let asleepCue = 6.0
        /// "Sonra" (3.5) and the offline check (3.7): a line holds this long.
        static let laterHold = 2.4
        static let lineHold = 2.4
        /// The bot's height on the void and the veil ("up"), as a share of the screen.
        static let botUp: CGFloat = 0.17
        /// The longest name (as BotPage).
        static let nameLimit = 16
        /// §7.7: where a key is made.
        static let keyPage = URL(string: "https://platform.claude.com/settings/keys")!
    }
}

/// Microphone and speech recognition: read, asked. Debug: `-permissions mic=<state>,speech=<state>` answers instead
/// of iOS (the simulator's alerts are not reliable in UI tests): granted, denied, unknown (asking grants), refuse
/// (asking denies).
@MainActor
enum Permissions {
    enum State: String { case granted, denied, unknown }

    #if DEBUG
    private static var fake: [String: String]? = {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-permissions"), i + 1 < a.count else { return nil }
        var out: [String: String] = [:]
        for part in a[i + 1].split(separator: ",") {
            let kv = part.split(separator: "=")
            if kv.count == 2 { out[String(kv[0])] = String(kv[1]) }
        }
        return out
    }()
    private static func fakeState(_ k: String) -> State? {
        guard let v = fake?[k] else { return nil }
        return v == "refuse" ? .unknown : State(rawValue: v) ?? .unknown
    }
    private static func fakeAsk(_ k: String) -> Bool? {
        guard let v = fake?[k] else { return nil }
        let yes = v == "granted" || v == "unknown"
        fake?[k] = yes ? "granted" : "denied"
        return yes
    }
    #endif

    static var mic: State {
        #if DEBUG
        if let s = fakeState("mic") { return s }
        #endif
        switch AVAudioApplication.shared.recordPermission {
        case .granted: return .granted
        case .denied: return .denied
        default: return .unknown
        }
    }

    static var speech: State {
        #if DEBUG
        if let s = fakeState("speech") { return s }
        #endif
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized: return .granted
        case .notDetermined: return .unknown
        default: return .denied   // restricted counts as refused (3.1)
        }
    }

    static func askMic() async -> Bool {
        #if DEBUG
        if let a = fakeAsk("mic") { return a }
        #endif
        return await AVAudioApplication.requestRecordPermission()
    }

    static func askSpeech() async -> Bool {
        #if DEBUG
        if let a = fakeAsk("speech") { return a }
        #endif
        return await withCheckedContinuation { c in SFSpeechRecognizer.requestAuthorization { c.resume(returning: $0 == .authorized) } }
    }
}
