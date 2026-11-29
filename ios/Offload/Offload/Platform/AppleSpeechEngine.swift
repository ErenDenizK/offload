import AVFoundation
import Speech
import OffloadKit

/// Apple's on-device speech (iOS 26 SpeechAnalyzer) inside our own stage; never the keyboard's
/// dictation (decision log §42). Turkish is checked at runtime: if the phone has no Turkish model,
/// `start` throws `.turkishUnsupported` and the stage offers typing.
///
/// Confirmed in Apple's documentation (developer.apple.com/documentation/speech, read 2026-11-29):
/// SpeechTranscriber(locale:preset:) and .progressiveTranscription, DictationTranscriber(locale:preset:)
/// and .progressiveLongDictation, supportedLocale(equivalentTo:), SpeechTranscriber.isAvailable,
/// AssetInventory.assetInstallationRequest(supporting:) / downloadAndInstall(),
/// SpeechAnalyzer(modules:options:), bestAvailableAudioFormat(compatibleWith:), start(inputSequence:),
/// finalizeAndFinishThroughEndOfInput(), cancelAndFinishNow(), AnalyzerInput(buffer:),
/// results / text / isFinal, AVAudioApplication.requestRecordPermission(), AVAudioEngine tap,
/// AVAudioConverter.convert(to:error:withInputFrom:). The helpers that would make the audio part
/// shorter (AnalyzerInputConverter, CaptureInputSequenceProvider) are iOS 27, so they are not used.
actor AppleSpeechEngine: SpeechEngine {
    enum Model: String, CaseIterable, Sendable {
        /// SpeechTranscriber: the general on-device model.
        case speech
        /// DictationTranscriber: the system dictation model, with punctuation (wider language list).
        case dictation
    }

    private enum Module {
        case speech(SpeechTranscriber)
        case dictation(DictationTranscriber)
    }

    let model: Model
    private let audio = AVAudioEngine()
    private var module: Module?
    private var analyzer: SpeechAnalyzer?
    private var inputBuilder: AsyncStream<AnalyzerInput>.Continuation?
    private var updates: AsyncStream<SpeechUpdate>.Continuation?
    private var resultsTask: Task<Void, Never>?
    private var finalized = ""
    private var volatile = ""

    init(model: Model) {
        self.model = model
    }

    func start() async throws(SpeechFailure) -> AsyncStream<SpeechUpdate> {
        guard await AVAudioApplication.requestRecordPermission() else { throw .microphoneDenied }
        guard await Self.recognitionAuthorized() else { throw .recognitionDenied }
        finalized = ""
        volatile = ""

        let turkish = Locale(identifier: "tr-TR")
        let speechModule: any SpeechModule
        switch model {
        case .speech:
            guard SpeechTranscriber.isAvailable else { throw .unavailable("SpeechTranscriber is not available on this device") }
            guard let locale = await SpeechTranscriber.supportedLocale(equivalentTo: turkish) else { throw .turkishUnsupported }
            let t = SpeechTranscriber(locale: locale, preset: .progressiveTranscription)
            module = .speech(t)
            speechModule = t
        case .dictation:
            guard let locale = await DictationTranscriber.supportedLocale(equivalentTo: turkish) else { throw .turkishUnsupported }
            let t = DictationTranscriber(locale: locale, preset: .progressiveLongDictation)
            module = .dictation(t)
            speechModule = t
        }

        // UNVERIFIED: https://developer.apple.com/documentation/speech/assetinventory/assetinstallationrequest(supporting:)
        // The calls are confirmed; not confirmed is whether the module types are Sendable, which Swift 6
        // needs to pass them from this actor to these nonisolated async calls (here and below).
        do {
            if let request = try await AssetInventory.assetInstallationRequest(supporting: [speechModule]) {
                try await request.downloadAndInstall()
            }
        } catch {
            throw .unavailable("the Turkish model could not be installed")
        }
        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [speechModule]) else {
            throw .unavailable("no audio format")
        }

        let analyzer = SpeechAnalyzer(modules: [speechModule])
        let (inputs, builder) = AsyncStream.makeStream(of: AnalyzerInput.self)
        do {
            try await analyzer.start(inputSequence: inputs)
        } catch {
            throw .unavailable("the analyzer did not start")
        }
        self.analyzer = analyzer
        inputBuilder = builder

        let (stream, continuation) = AsyncStream.makeStream(of: SpeechUpdate.self)
        updates = continuation
        resultsTask = Task { await self.readResults() }

        do {
            try startAudio(format: format, builder: builder)
        } catch {
            await stop()
            throw .unavailable("the microphone did not start")
        }
        return stream
    }

    func stop() async {
        if audio.isRunning { audio.stop() }
        audio.inputNode.removeTap(onBus: 0)
        inputBuilder?.finish()
        inputBuilder = nil
        if let analyzer {
            do { try await analyzer.finalizeAndFinishThroughEndOfInput() } catch { await analyzer.cancelAndFinishNow() }
        }
        analyzer = nil
        await resultsTask?.value
        resultsTask = nil
        module = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }

    // MARK: - Results

    private func readResults() async {
        do {
            switch module {
            case .speech(let t)?:
                for try await r in t.results { take(String(r.text.characters), isFinal: r.isFinal) }
            case .dictation(let t)?:
                for try await r in t.results { take(String(r.text.characters), isFinal: r.isFinal) }
            case nil:
                break
            }
        } catch {
            // The words heard so far are still delivered below.
        }
        updates?.yield(.final((finalized + volatile).trimmingCharacters(in: .whitespacesAndNewlines)))
        updates?.finish()
        updates = nil
    }

    /// Volatile results replace each other; final ones are appended.
    private func take(_ text: String, isFinal: Bool) {
        if isFinal {
            finalized += text
            volatile = ""
        } else {
            volatile = text
        }
        updates?.yield(.partial(finalized + volatile))
    }

    // MARK: - Audio

    private func startAudio(format: AVAudioFormat, builder: AsyncStream<AnalyzerInput>.Continuation) throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: [])
        try session.setActive(true, options: [])
        let input = audio.inputNode
        let inputFormat = input.outputFormat(forBus: 0)
        guard let converter = AVAudioConverter(from: inputFormat, to: format) else { throw SpeechFailure.unavailable("no converter") }
        input.installTap(onBus: 0, bufferSize: 4096, format: inputFormat, block: Self.tap(converter: converter, format: format, builder: builder))
        audio.prepare()
        try audio.start()
    }

    // UNVERIFIED: https://developer.apple.com/documentation/avfaudio/avaudioconverter/convert(to:error:withinputfrom:)
    // The declaration is confirmed; not confirmed is whether Swift 6 strict concurrency accepts this
    // tap closure (made nonisolated on purpose, because the tap runs on an audio thread and an
    // actor-isolated closure would trap there) and the mutable `consumed` captured by the input block.
    private nonisolated static func tap(converter: AVAudioConverter, format: AVAudioFormat,
                                        builder: AsyncStream<AnalyzerInput>.Continuation) -> AVAudioNodeTapBlock {
        { buffer, _ in
            let ratio = format.sampleRate / buffer.format.sampleRate
            let capacity = AVAudioFrameCount((Double(buffer.frameLength) * ratio).rounded(.up)) + 1
            guard let out = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: capacity) else { return }
            var consumed = false
            var error: NSError?
            let status = converter.convert(to: out, error: &error) { _, inputStatus in
                if consumed {
                    inputStatus.pointee = .noDataNow
                    return nil
                }
                consumed = true
                inputStatus.pointee = .haveData
                return buffer
            }
            if status != .error, out.frameLength > 0 { builder.yield(AnalyzerInput(buffer: out)) }
        }
    }

    // UNVERIFIED: https://developer.apple.com/documentation/speech/speechanalyzer
    // The docs do not say whether SpeechAnalyzer needs speech-recognition authorization (they only
    // need the microphone). Asked anyway, because the old API needs it and asking is harmless.
    private static func recognitionAuthorized() async -> Bool {
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized: return true
        case .denied, .restricted: return false
        case .notDetermined:
            return await withCheckedContinuation { c in
                SFSpeechRecognizer.requestAuthorization { c.resume(returning: $0 == .authorized) }
            }
        @unknown default: return false
        }
    }
}
