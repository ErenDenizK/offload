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
    /// The recogniser has finalised everything it heard (no volatile words pending): its own sign of a finished phrase.
    var settled: Bool { volatile.isEmpty && !finalized.isEmpty }

    /// True while the Turkish model downloads (the stage shows "Türkçe tanıma indiriliyor…").
    private let onDownload: @Sendable (Bool) -> Void

    init(model: Model, onDownload: @escaping @Sendable (Bool) -> Void = { _ in }) {
        self.model = model
        self.onDownload = onDownload
    }

    func start() async throws(SpeechFailure) -> AsyncStream<SpeechUpdate> {
        guard await AVAudioApplication.requestRecordPermission() else { SpeechDiagnostics.lastError = "microphone denied"; throw .microphoneDenied }
        guard await Self.recognitionAuthorized() else { SpeechDiagnostics.lastError = "speech recognition denied"; throw .recognitionDenied }
        finalized = ""
        volatile = ""

        // SpeechTranscriber first, DictationTranscriber when it has no Turkish (on iOS 27.2.1 SpeechTranscriber lists
        // 45 locales and no Turkish; DictationTranscriber lists tr_TR: BUILD_LOG "Turkish speech on the phone").
        let turkish = Locale(identifier: UserDefaults.standard.string(forKey: SettingsKey.speechLanguage) ?? SettingsKey.turkish)   // Settings › Ses ve dil
        var speechModule: (any SpeechModule)?
        search: for m in model == .speech ? [Model.speech, .dictation] : [.dictation] {
            switch m {
            case .speech:
                guard SpeechTranscriber.isAvailable,
                      let locale = await SpeechTranscriber.supportedLocale(equivalentTo: turkish) else { continue }
                let t = SpeechTranscriber(locale: locale, preset: .progressiveTranscription)
                module = .speech(t); speechModule = t
            case .dictation:
                guard let locale = await DictationTranscriber.supportedLocale(equivalentTo: turkish) else { continue }
                let t = DictationTranscriber(locale: locale, preset: .progressiveLongDictation)
                module = .dictation(t); speechModule = t
            }
            break search
        }
        guard let speechModule else {
            SpeechDiagnostics.lastError = "no Turkish locale in SpeechTranscriber or DictationTranscriber"
            throw .turkishUnsupported
        }

        // The Turkish model may still have to come to the phone: the stage says so calmly while it downloads.
        do {
            if await AssetInventory.status(forModules: [speechModule]) != .installed,
               let request = try await AssetInventory.assetInstallationRequest(supporting: [speechModule]) {
                onDownload(true)
                defer { onDownload(false) }
                try await request.downloadAndInstall()
            }
        } catch {
            SpeechDiagnostics.lastError = "asset install: \(error)"
            throw .unavailable("the Turkish model could not be installed: \(error)")
        }
        guard let format = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [speechModule]) else {
            SpeechDiagnostics.lastError = "no audio format for the module"
            throw .unavailable("no audio format")
        }

        let analyzer = SpeechAnalyzer(modules: [speechModule])
        let (inputs, builder) = AsyncStream.makeStream(of: AnalyzerInput.self)
        do {
            try await analyzer.start(inputSequence: inputs)
        } catch {
            SpeechDiagnostics.lastError = "analyzer start: \(error)"
            throw .unavailable("the analyzer did not start: \(error)")
        }
        self.analyzer = analyzer
        inputBuilder = builder

        let (stream, continuation) = AsyncStream.makeStream(of: SpeechUpdate.self)
        updates = continuation
        resultsTask = Task { await self.readResults() }

        do {
            try startAudio(format: format, builder: builder)
        } catch {
            SpeechDiagnostics.lastError = "audio start: \(error)"
            await stop()
            throw .unavailable("the microphone did not start: \(error)")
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
        // Back to playback that mixes with his audio (Feedback.ambientSession), not left on record.
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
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
            SpeechDiagnostics.lastError = "results: \(error)"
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
            // The input level for the light (LightInputs): RMS of the first channel.
            if let ch = buffer.floatChannelData?[0], buffer.frameLength > 0 {
                var sum: Float = 0
                for i in 0..<Int(buffer.frameLength) { sum += ch[i] * ch[i] }
                LightInputs.shared.voice(LightInputs.level(rms: (sum / Float(buffer.frameLength)).squareRoot()))
            }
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
