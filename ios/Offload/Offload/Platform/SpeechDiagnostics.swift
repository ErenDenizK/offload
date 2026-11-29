import AVFoundation
import Speech
import UIKit

/// What the phone reports about on-device Turkish speech (Settings → Tanılama, and `-speechDiag` on launch, which
/// prints the same lines to the console). Facts only; nothing here changes state.
enum SpeechDiagnostics {
    /// The last failure the engine met, with the system's own error text (kept for Tanılama).
    nonisolated(unsafe) static var lastError: String?

    static func report() async -> [(String, String)] {
        let tr = Locale(identifier: "tr-TR")
        func ids(_ l: [Locale]) -> String {
            let t = l.map(\.identifier).filter { $0.lowercased().hasPrefix("tr") }
            return "\(l.count) total; Turkish: \(t.isEmpty ? "none" : t.joined(separator: ", "))"
        }
        var out: [(String, String)] = []
        out.append(("iOS", await UIDevice.current.systemVersion))
        out.append(("Model", await UIDevice.current.model))
        out.append(("Microphone", "\(AVAudioApplication.shared.recordPermission.label)"))
        out.append(("Speech authorization", SFSpeechRecognizer.authorizationStatus().label))
        out.append(("SpeechTranscriber.isAvailable", "\(SpeechTranscriber.isAvailable)"))
        let st = await SpeechTranscriber.supportedLocale(equivalentTo: tr)
        out.append(("SpeechTranscriber tr-TR", st?.identifier ?? "not supported"))
        out.append(("SpeechTranscriber supported", ids(await SpeechTranscriber.supportedLocales)))
        out.append(("SpeechTranscriber installed", ids(await SpeechTranscriber.installedLocales)))
        if let st {
            let s = await AssetInventory.status(forModules: [SpeechTranscriber(locale: st, preset: .progressiveTranscription)])
            out.append(("SpeechTranscriber asset", "\(s)"))
        }
        let dt = await DictationTranscriber.supportedLocale(equivalentTo: tr)
        out.append(("DictationTranscriber tr-TR", dt?.identifier ?? "not supported"))
        out.append(("DictationTranscriber supported", ids(await DictationTranscriber.supportedLocales)))
        out.append(("DictationTranscriber installed", ids(await DictationTranscriber.installedLocales)))
        if let dt {
            let s = await AssetInventory.status(forModules: [DictationTranscriber(locale: dt, preset: .progressiveLongDictation)])
            out.append(("DictationTranscriber asset", "\(s)"))
        }
        out.append(("Reserved locales", await AssetInventory.reservedLocales.map(\.identifier).joined(separator: ", ")))
        out.append(("Last error", lastError ?? "none"))
        return out
    }
}

private extension AVAudioApplication.recordPermission {
    var label: String {
        switch self {
        case .granted: return "granted"
        case .denied: return "denied"
        case .undetermined: return "not asked yet"
        @unknown default: return "unknown"
        }
    }
}

private extension SFSpeechRecognizerAuthorizationStatus {
    var label: String {
        switch self {
        case .authorized: return "authorized"
        case .denied: return "denied"
        case .restricted: return "restricted"
        case .notDetermined: return "not asked yet"
        @unknown default: return "unknown"
        }
    }
}
