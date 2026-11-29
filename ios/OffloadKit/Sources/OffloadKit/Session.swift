import Foundation
import OffloadCore

/// What is kept between launches. `Undo` is not stored: undo is for the moment after a placing.
public struct Snapshot: Hashable, Codable, Sendable {
    public var state: OffloadState
    public var queue: OfflineQueue
    public var usage: UsageLog
    public var line: BotLine?

    public init(state: OffloadState = .init(), queue: OfflineQueue = .init(), usage: UsageLog = .init(), line: BotLine? = nil) {
        self.state = state
        self.queue = queue
        self.usage = usage
        self.line = line
    }
}

/// The slice as a pure state machine: idle → listening (partial words) → thinking → placing (undo
/// available) → idle, or unclear, or held (offline queue), or not placed (words stay on the stage).
/// It never reads a clock or does I/O: every event carries its time and every side effect is
/// returned for the caller to run. Calls run one at a time, oldest held transcript first.
public struct Session: Sendable {
    public enum Phase: Hashable, Sendable {
        case idle
        case listening(words: String)
        case thinking(words: String)
        case placing(Placing)
        case unclear(words: String, question: String?, choices: [String])
        /// Kept in the queue; placed when the call can go through.
        case held(words: String, reason: InterpretFailure)
        /// Could not be placed as said; the words stay on the stage to say again or edit.
        case notPlaced(words: String, reason: InterpretFailure)
    }

    public struct Placing: Hashable, Sendable {
        public var token: Int
        public var added: [ThingID]
        public var changed: [ThingID]
    }

    /// One call to the interpreter. `now` is when the words were said.
    public struct Call: Hashable, Sendable {
        public var token: Int
        public var heldID: Int
        public var transcript: String
        public var state: OffloadState
        public var now: Now
    }

    public enum Event: Hashable, Sendable {
        /// The app opened or came back: re-plan works for today, retry held transcripts.
        case appeared
        /// Try held transcripts again (network came back, a key was entered).
        case retryHeld
        /// `voice: false` is the typed path.
        case startListening(voice: Bool)
        case words(String)
        case finish(String)
        case cancel
        case interpreted(token: Int, InterpretResult)
        case settled(token: Int)
        case undo
        /// A choice in a thing's pop.
        case choose(ThingID, Action)
        /// A choice under an "unclear" question.
        case answer(String)
        case dismiss
        case eraseAll
    }

    public enum Effect: Hashable, Sendable {
        case startSpeech
        case stopSpeech
        case interpret(Call)
        case persist
        /// Send `.settled(token)` after this many seconds.
        case settle(token: Int, after: TimeInterval)
        /// Remove every stored file (and the key).
        case erase
    }

    public static let placingSeconds: TimeInterval = 2.6

    public private(set) var state: OffloadState
    public private(set) var queue: OfflineQueue
    public private(set) var usage: UsageLog
    public private(set) var phase: Phase = .idle
    /// The bot's one line.
    public private(set) var line: BotLine?
    public private(set) var inFlight: Call?
    private var lastUndo: Outcome?
    /// The held transcript the stage is waiting for.
    private var stageHeldID: Int?
    private var token = 0
    public var calendar: Calendar = .offload

    public init(_ snapshot: Snapshot = .init()) {
        state = snapshot.state
        queue = snapshot.queue
        usage = snapshot.usage
        line = snapshot.line
    }

    public var snapshot: Snapshot { Snapshot(state: state, queue: queue, usage: usage, line: line) }
    public var canUndo: Bool { lastUndo != nil }

    public mutating func handle(_ event: Event, at date: Date) -> [Effect] {
        let now = Now(date, calendar: calendar)
        switch event {
        case .appeared:
            state = Reducer.settle(state, now: now)
            return [.persist] + startNextCall()

        case .retryHeld:
            return startNextCall()

        case .startListening(let voice):
            switch phase {
            case .listening, .thinking: return []
            default:
                phase = .listening(words: "")
                return voice ? [.startSpeech] : []
            }

        case .words(let w):
            guard case .listening = phase else { return [] }
            phase = .listening(words: w)
            return []

        case .finish(let text):
            switch phase {
            case .listening, .notPlaced, .unclear: break
            default: return []
            }
            return [.stopSpeech] + submit(text, at: date)

        case .cancel:
            switch phase {
            case .listening:
                phase = .idle
                return [.stopSpeech]
            case .thinking:
                // The words are already held; the answer will still be placed, quietly.
                stageHeldID = nil
                phase = .idle
                return []
            default: return []
            }

        case .interpreted(let t, let result):
            guard let call = inFlight, call.token == t else { return [] }
            inFlight = nil
            return receive(call, result, now: now, at: date)

        case .settled(let t):
            if case .placing(let p) = phase, p.token == t { phase = .idle }
            return []

        case .undo:
            guard let last = lastUndo else { return [] }
            state = Reducer.undo(last, in: state)
            lastUndo = nil
            line = .undone
            if case .placing = phase { phase = .idle }
            return [.persist]

        case .choose(let id, let action):
            guard action.target == id else { return [] }
            let out = Reducer.reduce(state, [Op(action)], now: now)
            guard !out.applied.isEmpty else { return [] }
            state = out.state
            lastUndo = out
            line = .placed(PlacedSummary(out.applied))
            return [.persist]

        case .answer(let choice):
            guard case .unclear(let words, let question, _) = phase else { return [] }
            let text = "\(words)\n(\(question ?? "Seçilen"): \(choice))"
            return submit(text, at: date)

        case .dismiss:
            switch phase {
            case .held, .notPlaced, .unclear: phase = .idle
            default: break
            }
            return []

        case .eraseAll:
            self = Session()
            return [.erase]
        }
    }

    // MARK: - Steps

    private mutating func submit(_ text: String, at date: Date) -> [Effect] {
        let words = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !words.isEmpty else {
            phase = .idle
            line = .nothingHeard
            return []
        }
        // Held before the call: nothing he says is lost, even if the app closes now.
        let item = queue.hold(words, at: date)
        stageHeldID = item.id
        phase = .thinking(words: words)
        return [.persist] + startNextCall()
    }

    private mutating func startNextCall() -> [Effect] {
        guard inFlight == nil, let item = queue.first else { return [] }
        token += 1
        queue.markAttempt(item.id)
        let call = Call(token: token, heldID: item.id, transcript: item.text, state: state, now: Now(item.saidAt, calendar: calendar))
        inFlight = call
        return [.interpret(call)]
    }

    private mutating func receive(_ call: Call, _ result: InterpretResult, now: Now, at date: Date) -> [Effect] {
        if let u = result.usage { usage.record(u, at: date) }
        let onStage = call.heldID == stageHeldID
        var effects: [Effect] = []
        switch result.outcome {
        case .success(let understanding):
            // Applied against the state as it is now, not as it was when the call left.
            // The held id makes the batch idempotent: a retried answer is never applied twice.
            let out = Reducer.reduce(state, understanding.ops, now: now, source: call.transcript, utterance: "held-\(call.heldID)")
            if out.applied.isEmpty, case .unclear(let q, let choices)? = out.unclear {
                if onStage {
                    queue.remove(call.heldID)
                    phase = .unclear(words: call.transcript, question: q, choices: choices)
                    line = .unclear(question: q)
                    stageHeldID = nil
                } else {
                    queue.setAside(call.heldID)
                }
            } else {
                queue.remove(call.heldID)
                state = out.state
                if !out.applied.isEmpty { lastUndo = out }
                line = out.say.map(BotLine.said) ?? .placed(PlacedSummary(out.applied))
                if onStage {
                    let before = Set(call.state.things.map(\.id))
                    let added = out.state.things.map(\.id).filter { !before.contains($0) }
                    let changed = out.applied.compactMap(\.action.target)
                    phase = .placing(Placing(token: call.token, added: added, changed: changed))
                    stageHeldID = nil
                    effects.append(.settle(token: call.token, after: Self.placingSeconds))
                }
            }
            effects.append(.persist)
            return effects + startNextCall()

        case .failure(let f):
            switch f.policy {
            case .hold:
                // Stay in the queue; the next try comes with `.appeared` or `.retryHeld`.
                if let stageID = stageHeldID, let item = queue.item(stageID) {
                    phase = .held(words: item.text, reason: f)
                    stageHeldID = nil
                }
                line = .failure(f)
                return [.persist]
            case .keepOnStage:
                queue.setAside(call.heldID)
                if onStage {
                    phase = .notPlaced(words: call.transcript, reason: f)
                    line = .failure(f)
                    stageHeldID = nil
                }
                return [.persist] + startNextCall()
            }
        }
    }
}
