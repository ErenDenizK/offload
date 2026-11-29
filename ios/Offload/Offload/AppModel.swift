import Foundation
import Observation
import OffloadCore
import OffloadKit

/// Which engine fills the stage.
enum EngineChoice: String, CaseIterable, Identifiable {
    case appleSpeech
    case appleDictation
    case typed
    var id: String { rawValue }
}

/// The one object the views read. It feeds events to the pure `Session` and runs the effects it
/// returns: speech, the Claude call, saving, timers. All decisions live in OffloadKit.
@MainActor @Observable
final class AppModel {
    private(set) var session: Session
    /// A problem starting speech; the stage offers typing instead.
    private(set) var speechProblem: SpeechFailure?
    private(set) var keyCheck: KeyCheck?
    private(set) var isChecking = false
    private(set) var hasKey: Bool
    /// True while the stage takes typed words.
    private(set) var typing = false

    var engine: EngineChoice {
        didSet { UserDefaults.standard.set(engine.rawValue, forKey: Self.engineKey) }
    }

    private let store: SnapshotStore?
    private let interpreter: Interpreter
    /// The tool loop for questions and plans (same transport and models config as the fast path).
    private let assistant: Assistant
    private let keychain = Keychain()
    private let typedEngine = TypedEngine()
    private var activeEngine: (any SpeechEngine)?
    private var listenTask: Task<Void, Never>?
    private var watcher: NetworkWatcher?
    private static let engineKey = "speechEngine"

    init() {
        let store = try? SnapshotStore.appDefault()
        self.store = store
        // An unreadable file is moved aside by the store (never overwritten); the app starts empty.
        var snapshot = Snapshot()
        if case .loaded(let s)? = store?.load() { snapshot = s }
        session = Session(snapshot)
        let language = AppLanguage(code: Bundle.main.preferredLocalizations.first)
        let config = InterpreterConfig(language: language)
        interpreter = Interpreter(transport: URLSessionTransport(), config: config)
        assistant = Assistant(transport: URLSessionTransport(), config: config)
        engine = UserDefaults.standard.string(forKey: Self.engineKey).flatMap(EngineChoice.init(rawValue:)) ?? .appleSpeech
        hasKey = Keychain().read() != nil
        watcher = NetworkWatcher { [weak self] in
            Task { @MainActor in self?.send(.retryHeld) }
        }
        session.assistantPricing = config.models.assistant.pricing
    }

    var now: Now { Now(Date(), calendar: .offload) }

    // MARK: Events

    func send(_ event: Session.Event) {
        let effects = session.handle(event, at: Date())
        for effect in effects { run(effect) }
    }

    /// The mic or keyboard button on home.
    func beginListening(voice: Bool) {
        speechProblem = nil
        let useVoice = voice && engine != .typed
        typing = !useVoice
        send(.startListening(voice: useVoice))
        if !useVoice { startEngine(typedEngine) }
    }

    /// "Tamam" on the stage: the engine stops and its final text finishes the utterance.
    func finishListening() {
        guard let engine = activeEngine else {
            if case .listening(let w) = session.phase { send(.finish(w)) }
            return
        }
        Task { await engine.stop() }
    }

    /// Typing on the stage.
    func type(_ text: String) {
        if typing {
            let engine = typedEngine
            Task { await engine.type(text) }
        } else {
            send(.words(text))
        }
    }

    /// Switch the open stage to the keyboard, keeping the words heard so far.
    func switchToTyping() {
        let words: String = { if case .listening(let w) = session.phase { return w } else { return "" } }()
        stopEngine()
        typing = true
        startEngine(typedEngine, initial: words)
    }

    func cancelListening() {
        stopEngine()
        send(.cancel)
    }

    /// Resend words kept on the stage (after "Tam anlayamadım"), possibly edited.
    func resend(_ text: String) { send(.finish(text)) }

    // MARK: Effects

    private func run(_ effect: Session.Effect) {
        switch effect {
        case .startSpeech:
            switch engine {
            case .appleSpeech: startEngine(AppleSpeechEngine(model: .speech))
            case .appleDictation: startEngine(AppleSpeechEngine(model: .dictation))
            case .typed: startEngine(typedEngine)
            }
        case .stopSpeech:
            stopEngine()
        case .interpret(let call):
            let key = keychain.read()
            let interpreter = interpreter
            Task {
                let result = await interpreter.interpret(call.transcript, state: call.state, now: call.now, key: key)
                self.send(.interpreted(token: call.token, result))
            }
        case .assist(let call):
            let key = keychain.read()
            let assistant = assistant
            Task {
                let result = await assistant.turn(call.conversation, words: call.words, state: call.state, now: call.now, key: key)
                self.send(.assisted(token: call.token, result))
            }
        case .persist:
            try? store?.save(session.snapshot)
        case .settle(let token, let seconds):
            Task {
                try? await Task.sleep(for: .seconds(seconds))
                self.send(.settled(token: token))
            }
        case .erase:
            stopEngine()
            try? store?.erase()
            keychain.delete()
            hasKey = false
            keyCheck = nil
        }
    }

    private func startEngine(_ engine: any SpeechEngine, initial: String = "") {
        stopEngine()
        activeEngine = engine
        typing = engine is TypedEngine
        listenTask = Task {
            do throws(SpeechFailure) {
                let stream = try await engine.start()
                if !initial.isEmpty, let typed = engine as? TypedEngine { await typed.type(initial) }
                for await update in stream {
                    switch update {
                    case .partial(let w): self.send(.words(w))
                    case .final(let w): self.activeEngine = nil; self.send(.finish(w))
                    }
                }
            } catch {
                // `error` is a SpeechFailure (typed throws). The stage stays open for typing.
                self.speechProblem = error
                self.activeEngine = nil
                self.switchToTyping()
            }
        }
    }

    private func stopEngine() {
        listenTask?.cancel()
        listenTask = nil
        if let engine = activeEngine {
            activeEngine = nil
            Task { await engine.stop() }
        }
    }

    // MARK: Settings

    func saveKey(_ key: String) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        hasKey = keychain.save(trimmed)
        keyCheck = nil
        if hasKey { send(.retryHeld) }
    }

    func removeKey() {
        keychain.delete()
        hasKey = false
        keyCheck = nil
    }

    /// "Sına": one free call with the stored key.
    func checkKey() {
        guard let key = keychain.read() else { keyCheck = .failed(.noKey); return }
        isChecking = true
        let interpreter = interpreter
        Task {
            let result = await interpreter.check(key: key)
            self.keyCheck = result
            self.isChecking = false
        }
    }

    func eraseAll() { send(.eraseAll) }
}
