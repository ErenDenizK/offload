/// One update from a speech engine: the words so far, then the final text once.
public enum SpeechUpdate: Hashable, Sendable {
    case partial(String)
    case final(String)
}

/// Why an engine could not start. The stage says it calmly and offers typing.
public enum SpeechFailure: Error, Hashable, Sendable {
    case microphoneDenied
    case recognitionDenied
    case turkishUnsupported
    case unavailable(String)

    public var line: String {
        switch self {
        case .microphoneDenied: return Copy.micDenied
        case .recognitionDenied: return Copy.speechDenied
        case .turkishUnsupported: return Copy.turkishUnsupported
        case .unavailable: return Copy.speechUnavailable
        }
    }
}

/// Speech behind one interface: Apple's on-device engine, the typed path, later a cloud engine.
/// Never the system keyboard's dictation (decision log §42).
public protocol SpeechEngine: Sendable {
    /// Starts listening. The stream yields partial text and ends after one `.final`.
    func start() async throws(SpeechFailure) -> AsyncStream<SpeechUpdate>
    /// Stops listening; the stream then yields `.final` with what was heard and ends.
    func stop() async
}

/// The typed path: the stage's text field is the engine. `submit` ends the stream.
public actor TypedEngine: SpeechEngine {
    private var continuation: AsyncStream<SpeechUpdate>.Continuation?
    private var text = ""

    public init() {}

    public func start() async throws(SpeechFailure) -> AsyncStream<SpeechUpdate> {
        continuation?.finish()
        text = ""
        let (stream, c) = AsyncStream.makeStream(of: SpeechUpdate.self)
        continuation = c
        return stream
    }

    public func type(_ newText: String) {
        text = newText
        continuation?.yield(.partial(newText))
    }

    public func stop() async {
        continuation?.yield(.final(text))
        continuation?.finish()
        continuation = nil
    }
}
