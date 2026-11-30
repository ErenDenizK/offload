import Foundation
import OffloadCore

/// What is kept between launches. `Undo` is not stored: undo is for the moment after a placing.
public struct Snapshot: Hashable, Codable, Sendable {
    public var state: OffloadState
    public var queue: OfflineQueue
    public var usage: UsageLog
    public var line: BotLine?
    /// When the app was last open (for "a date passed while away").
    public var lastOpened: Date?
    /// Opening offers already shown; each key carries its day, so an offer comes back at most once a day.
    public var shownOffers: [String]?
    /// The on-device trace (`Trace.swift`); never sent anywhere.
    public var trace: TraceLog?

    public init(state: OffloadState = .init(), queue: OfflineQueue = .init(), usage: UsageLog = .init(), line: BotLine? = nil,
                lastOpened: Date? = nil, shownOffers: [String]? = nil, trace: TraceLog? = nil) {
        self.state = state
        self.queue = queue
        self.usage = usage
        self.line = line
        self.lastOpened = lastOpened
        self.shownOffers = shownOffers
        self.trace = trace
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
        /// One date the code could not settle, asked after the rest of the utterance was placed.
        /// The candidates are choices (`.pickDate`); he may also say or type an answer (`.startListening`
        /// then `.finish`), which goes through the same date resolver; `.dismiss` leaves the field empty.
        case dateQuestion(words: String, ask: DateAsk)
        /// A change to agree to: the bot's one line, the effect rows, Evet / Hayır / say something else.
        case proposal(Proposal)
        /// The assistant's short answer, or its one question with ready answers.
        case assistant(AssistantTurn)
    }

    public struct Proposal: Hashable, Sendable {
        public enum Source: Hashable, Sendable {
            /// The assistant's line; nil when it broke the voice rules (the app shows its template).
            case assistant(line: String?)
            /// A capture that would change things he did not name (the effect gate).
            case gate
            /// The quiet line on opening.
            case offer(Offer.Kind)
        }
        public var words: String
        public var source: Source
        /// nil for an offer with no ready move: only "Kalsın" and "say something else".
        public var draft: Draft?
        /// The model's named answers, kept for the app; Evet and Hayır are always there.
        public var answers: [String]
        var offerKey: String?
        /// The trace record this proposal belongs to.
        var traceID: String?
    }

    public struct AssistantTurn: Hashable, Sendable {
        public var words: String
        /// nil when the model's text broke the voice rules: the app shows its template line.
        public var text: String?
        /// Ready answers to a question (empty for a plain reply).
        public var answers: [String]
    }

    /// One line of the short conversation shown above the stage (the app shows the last two).
    public struct LogLine: Hashable, Sendable {
        public var fromUser: Bool
        /// nil: the app's template line.
        public var text: String?
    }

    /// One assistant turn to run: his words and the conversation so far.
    public struct AssistCall: Hashable, Sendable {
        public var token: Int
        public var heldID: Int
        public var words: String
        public var conversation: Conversation
        public var state: OffloadState
        public var now: Now
    }

    /// A date field to ask about: its words, the readings to choose from (empty when the words were
    /// not understood: "when?"), and what the answer changes.
    public struct DateAsk: Hashable, Sendable {
        public enum Target: Hashable, Sendable {
            /// A thing that is placed (or a move or edit that waits): the answer sets its day or deadline.
            case thing(ThingID)
            /// A fixed entry that cannot exist without its time: the answer adds it.
            case add(NewThing)
        }
        public var field: DateField
        public var phrase: String
        public var candidates: [Moment]
        public var target: Target
    }

    public struct Placing: Hashable, Sendable {
        public var token: Int
        public var added: [ThingID]
        public var changed: [ThingID]
        /// The words each applied operation came from, as said (the model's `span`), in order. The
        /// stage lights these in the transcript while it places; known only after the answer.
        public var caught: [String] = []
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
        /// A candidate chosen under a date question.
        case pickDate(Moment)
        case assisted(token: Int, AssistResult)
        /// "Evet" on a proposal card: applies its draft as one undoable utterance.
        case accept
        /// "Hayır": nothing changes.
        case decline
        case dismiss
        case eraseAll
    }

    public enum Effect: Hashable, Sendable {
        case startSpeech
        case stopSpeech
        case interpret(Call)
        /// Run one assistant turn (`Assistant.turn`) and send `.assisted`.
        case assist(AssistCall)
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
    /// Everything one utterance changed (its batch and the answers to its date questions), undone together.
    private var lastUndo: [Outcome]?
    /// Date questions still to ask, the current one first, with the words they came from.
    private var asks: [(words: String, ask: DateAsk)] = []
    /// The placing tour of an utterance whose date questions come first.
    private var placingAfterAsks: Placing?
    /// Listening was started to answer the current date question.
    private var answering = false
    /// Reads spoken answers to date questions (Turkish with English words).
    public var dates: any DateResolver = TableDateResolver(.mixed)
    public private(set) var assistInFlight: AssistCall?
    public private(set) var conversation: Conversation?
    /// The short conversation, newest last.
    public private(set) var log: [LogLine] = []
    /// Held ids whose words go to the assistant (routed there, or said inside a conversation).
    private var toAssistant: Set<Int> = []
    private var conversations = 0
    private var lastAssistantAt: Date?
    private var lastUndoAt: Date?
    /// Listening was started from a proposal or an assistant turn.
    private var answeringAssistant = false
    private var lastOpened: Date?
    private var shownOffers: [String] = []
    /// Pricing of the assistant's model, for the usage log.
    public var assistantPricing: Pricing = ModelConfig.testing.fast.pricing
    /// The on-device trace of how utterances were handled (no words unless `setTraceStoresText(true)`).
    public private(set) var trace: TraceLog
    /// Pricing of the fast path's model, for the trace's cost estimate.
    public var fastPricing: Pricing = ModelConfig.testing.fast.pricing
    private var eventDate = Date(timeIntervalSince1970: 0)
    private var callStartedAt: Date?
    /// The last placing, for "undone soon after".
    private var lastPlacedTrace: (id: String, at: Date)?
    /// How long after the assistant's last turn (or an undo) his next words still go to it.
    public static let continuitySeconds: TimeInterval = 120
    /// The held transcript the stage is waiting for.
    private var stageHeldID: Int?
    private var token = 0
    public var calendar: Calendar = .offload

    public init(_ snapshot: Snapshot = .init()) {
        state = snapshot.state
        queue = snapshot.queue
        usage = snapshot.usage
        line = snapshot.line
        lastOpened = snapshot.lastOpened
        shownOffers = snapshot.shownOffers ?? []
        trace = snapshot.trace ?? TraceLog()
    }

    /// The owner's debug switch: keep his words in the trace (on the device only). Turning it off erases them.
    public mutating func setTraceStoresText(_ on: Bool) {
        trace.storesText = on
        if !on { for r in trace.records where r.text != nil { trace.update(r.utterance) { $0.text = nil } } }
    }

    /// The report for Settings and the owner's export.
    public var traceReport: TraceReport { TraceReport.make(trace.records, calendar: calendar) }

    public var snapshot: Snapshot {
        Snapshot(state: state, queue: queue, usage: usage, line: line, lastOpened: lastOpened, shownOffers: shownOffers.isEmpty ? nil : shownOffers,
                 trace: trace.records.isEmpty ? nil : trace)
    }
    public var canUndo: Bool { lastUndo != nil }

    public mutating func handle(_ event: Event, at date: Date) -> [Effect] {
        let now = Now(date, calendar: calendar)
        eventDate = date
        switch event {
        case .appeared:
            state = Reducer.settle(state, now: now)
            let seen = lastOpened.map { Now($0, calendar: calendar) }
            lastOpened = date
            shownOffers = shownOffers.filter { $0.hasSuffix(now.day.iso) }
            if phase == .idle, let offer = Offers.first(state, now: now, lastSeen: seen), !shownOffers.contains(offer.key + "@" + now.day.iso) {
                trace.begin(offer.key + "@" + now.day.iso, words: "", at: date, versions: [])
                trace.update(offer.key + "@" + now.day.iso) { $0.proposal = "shown"; $0.route = "offer" }
                phase = .proposal(Proposal(words: "", source: .offer(offer.kind), draft: offer.draft, answers: [], offerKey: offer.key,
                                           traceID: offer.key + "@" + now.day.iso))
            }
            return [.persist] + startNextCall()

        case .retryHeld:
            return startNextCall()

        case .startListening(let voice):
            switch phase {
            case .listening, .thinking: return []
            default:
                if case .dateQuestion = phase { answering = true }
                switch phase {
                case .proposal, .assistant: answeringAssistant = true
                default: break
                }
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
            if answering {
                answering = false
                return [.stopSpeech] + answerDate(text, now: now)
            }
            return [.stopSpeech] + submit(text, at: date)

        case .pickDate(let m):
            guard case .dateQuestion = phase else { return [] }
            return settleAsk(with: m, now: now)

        case .assisted(let t, let result):
            guard let call = assistInFlight, call.token == t else { return [] }
            assistInFlight = nil
            return receiveAssist(call, result, now: now, at: date)

        case .accept:
            return accept(now: now, at: date)

        case .decline:
            guard case .proposal(let p) = phase else { return [] }
            conversation?.note("he said no; nothing changed")
            conversation?.clearShown()
            if let id = p.traceID { trace.update(id) { $0.proposal = "declined" } }
            closeOffer(p, now: now)
            phase = .idle
            return [.persist] + nextAsk()

        case .cancel:
            switch phase {
            case .listening:
                phase = .idle
                if answering {
                    // Back to the question he was answering.
                    answering = false
                    return [.stopSpeech] + nextAsk()
                }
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
            if case .placing(let p) = phase, p.token == t { phase = .idle; return nextAsk() }
            return []

        case .undo:
            guard let outcomes = lastUndo else { return [] }
            state = outcomes.reversed().reduce(state) { Reducer.undo($1, in: $0) }
            lastUndo = nil
            lastUndoAt = date  // his next words may say what he meant instead: they go to the assistant
            if let last = lastPlacedTrace, date.timeIntervalSince(last.at) <= TraceLog.undoWindow {
                trace.update(last.id) { $0.undoneAfter = date.timeIntervalSince(last.at) }
            }
            lastPlacedTrace = nil
            asks = []
            placingAfterAsks = nil
            answering = false
            line = .undone
            if case .placing = phase { phase = .idle }
            return [.persist]

        case .choose(let id, let action):
            guard action.target == id else { return [] }
            let out = Reducer.reduce(state, [Op(action)], now: now)
            guard !out.applied.isEmpty else { return [] }
            state = out.state
            lastUndo = [out]
            line = .placed(PlacedSummary(out.applied))
            return [.persist]

        case .answer(let choice):
            if case .assistant = phase {
                answeringAssistant = true
                return submit(choice, at: date)
            }
            guard case .unclear(let words, let question, _) = phase else { return [] }
            let text = "\(words)\n(\(question ?? "Seçilen"): \(choice))"
            return submit(text, at: date)

        case .dismiss:
            switch phase {
            case .held, .notPlaced, .unclear:
                phase = .idle
                return nextAsk()
            case .dateQuestion:
                // The field stays empty; the thing is already held without it.
                asks.removeFirst()
                return nextAsk()
            case .proposal:
                return handle(.decline, at: date)
            case .assistant:
                phase = .idle
                return nextAsk()
            default: return []
            }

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
        trace.begin("held-\(item.id)", words: words, at: date, versions: [PromptVersions.fast])
        // Continuity, by state and time, never by his words: inside a conversation the assistant hears him.
        let recent = { (d: Date?) in d.map { date.timeIntervalSince($0) <= Self.continuitySeconds } ?? false }
        if answeringAssistant || recent(lastAssistantAt) || recent(lastUndoAt) { toAssistant.insert(item.id) }
        answeringAssistant = false
        lastUndoAt = nil
        phase = .thinking(words: words)
        return [.persist] + startNextCall()
    }

    private mutating func startNextCall() -> [Effect] {
        guard inFlight == nil, assistInFlight == nil, let item = queue.first else { return [] }
        token += 1
        queue.markAttempt(item.id)
        callStartedAt = eventDate
        if toAssistant.contains(item.id) {
            guard item.id == stageHeldID else {
                // The assistant needs him there: a question held from earlier waits aside, never lost.
                toAssistant.remove(item.id)
                queue.setAside(item.id)
                return startNextCall()
            }
            let now = Now(item.saidAt, calendar: calendar)
            if conversation.map({ $0.isStale(at: item.saidAt) }) ?? true {
                conversations += 1
                // Held ids are persisted and only grow, so draft ids never repeat (they are utterance ids).
                conversation = Conversation(id: "a\(item.id)")
                log = []
            }
            let call = AssistCall(token: token, heldID: item.id, words: item.text, conversation: conversation!, state: state, now: now)
            assistInFlight = call
            return [.assist(call)]
        }
        let call = Call(token: token, heldID: item.id, transcript: item.text, state: state, now: Now(item.saidAt, calendar: calendar))
        inFlight = call
        return [.interpret(call)]
    }

    // MARK: - Date questions

    /// One ask per date question of a batch, pointing at what its answer changes.
    static func asks(for out: Outcome, ops: [Op]) -> [DateAsk] {
        out.questions.compactMap { q in
            guard q.op < ops.count else { return nil }
            let target: DateAsk.Target
            if let j = out.appliedAt.firstIndex(of: q.op) {
                // Applied without the field: an added thing, or an edit's target.
                guard let id = out.undos[j].added.first ?? out.applied[j].action.target else { return nil }
                target = .thing(id)
            } else {
                // Skipped because it means nothing without the date: a move, or a fixed entry.
                switch ops[q.op].action {
                case .move(let id, _): target = .thing(id)
                case .add(let n): target = .add(n)
                default: return nil
                }
            }
            return DateAsk(field: q.field, phrase: q.phrase, candidates: q.candidates, target: target)
        }
    }

    /// Shows the next date question, or the placing tour that waited for them, or idle.
    private mutating func nextAsk() -> [Effect] {
        if let next = asks.first {
            phase = .dateQuestion(words: next.words, ask: next.ask)
            return []
        }
        if let p = placingAfterAsks {
            placingAfterAsks = nil
            phase = .placing(p)
            return [.settle(token: p.token, after: Self.placingSeconds)]
        }
        if case .dateQuestion = phase { phase = .idle }
        return []
    }

    /// A spoken or typed answer, read by the same date resolver as the model's words.
    private mutating func answerDate(_ text: String, now: Now) -> [Effect] {
        guard var current = asks.first else { phase = .idle; return [] }
        let back = { (s: inout Session, ask: DateAsk) in s.phase = .dateQuestion(words: current.words, ask: ask) }
        guard let reading = dates.resolve(text, now: now), !reading.isRepeating else { back(&self, current.ask); return [] }
        if reading.isUndated {
            asks.removeFirst()
            return nextAsk()
        }
        if reading.candidates.count == 1 { return settleAsk(with: reading.candidates[0], now: now) }
        // Still more than one reading: keep those that were already offered, if that settles it.
        let offered = reading.candidates.filter { c in current.ask.candidates.contains { $0.day == c.day } }
        if offered.count == 1 { return settleAsk(with: offered[0], now: now) }
        current.ask.candidates = reading.candidates
        asks[0] = current
        back(&self, current.ask)
        return []
    }

    private mutating func settleAsk(with m: Moment, now: Now) -> [Effect] {
        guard let current = asks.first else { return [] }
        let when: When = m.time.map { .time(m.day, $0) } ?? .day(m.day, part: m.part)
        let action: Action
        switch (current.ask.field, current.ask.target) {
        case (.deadline, .thing(let id)): action = .edit(id, ThingPatch(deadline: .set(Deadline(day: m.day, time: m.time))))
        case (.deadline, .add(var n)): n.deadline = Deadline(day: m.day, time: m.time); action = .add(n)
        case (.when, .thing(let id)): action = .move(id, when)
        case (.when, .add(var n)): n.when = when; action = .add(n)
        }
        let out = Reducer.reduce(state, [Op(action)], now: now)
        guard !out.applied.isEmpty else {
            // Not usable for this thing (a fixed entry needs a clock time): ask again.
            phase = .dateQuestion(words: current.words, ask: current.ask)
            return []
        }
        state = out.state
        lastUndo = (lastUndo ?? []) + [out]
        switch current.ask.target {
        case .add: if let id = out.undos.first?.added.first { placingAfterAsks?.added.append(id) }
        case .thing(let id):
            if let p = placingAfterAsks, !p.added.contains(id), !p.changed.contains(id) { placingAfterAsks?.changed.append(id) }
        }
        asks.removeFirst()
        return [.persist] + nextAsk()
    }

    // MARK: - The assistant

    private mutating func receiveAssist(_ call: AssistCall, _ result: AssistResult, now: Now, at date: Date) -> [Effect] {
        for u in result.usage { usage.record(u, at: date, pricing: assistantPricing) }
        let tid = "held-\(call.heldID)"
        trace.begin(tid, words: call.words, at: date, versions: [PromptVersions.fast])
        trace.update(tid) { r in
            if !r.promptVersions.contains(PromptVersions.assistant) { r.promptVersions.append(PromptVersions.assistant) }
            if r.route == nil { r.route = "assistant" }
        }
        // One latency for the whole turn, shared out over its requests; tokens per request.
        let turnMs = callStartedAt.map { max(0, Int(date.timeIntervalSince($0) * 1000)) } ?? 0
        for (k, u) in result.usage.enumerated() {
            let ms = result.usage.isEmpty ? 0 : turnMs / result.usage.count + (k == 0 ? turnMs % result.usage.count : 0)
            trace.update(tid) { $0.calls.append(.init(path: "assistant", latencyMs: ms, usage: u, costUSD: assistantPricing.cost(u))) }
        }
        conversation = result.conversation
        conversation?.lastActivity = date
        lastAssistantAt = date
        let onStage = call.heldID == stageHeldID
        switch result.outcome {
        case .failure(let f):
            trace.update(tid) { $0.error = TraceLog.code(f) }
            switch f.policy {
            case .hold:
                if onStage { phase = .held(words: call.words, reason: f); stageHeldID = nil }
                line = .failure(f)
                return [.persist]
            case .keepOnStage:
                toAssistant.remove(call.heldID)
                queue.setAside(call.heldID)
                if onStage { phase = .notPlaced(words: call.words, reason: f); line = .failure(f); stageHeldID = nil }
                return [.persist] + startNextCall()
            }
        case .success(let end):
            toAssistant.remove(call.heldID)
            queue.remove(call.heldID)
            log.append(LogLine(fromUser: true, text: call.words))
            guard onStage else { return [.persist] + startNextCall() }
            stageHeldID = nil
            var effects: [Effect] = [.persist]
            switch end {
            case .proposal(let draft, let l, let answers):
                log.append(LogLine(fromUser: false, text: l))
                trace.update(tid) { $0.proposal = "shown" }
                phase = .proposal(Proposal(words: call.words, source: .assistant(line: l), draft: draft, answers: answers, offerKey: nil, traceID: tid))
            case .ask(let q, let answers):
                log.append(LogLine(fromUser: false, text: q))
                phase = .assistant(AssistantTurn(words: call.words, text: q, answers: answers))
            case .reply(let text):
                log.append(LogLine(fromUser: false, text: text))
                line = text.map(BotLine.said)
                phase = .assistant(AssistantTurn(words: call.words, text: text, answers: []))
            case .apply(let draft):
                trace.update(tid) { $0.proposal = "accepted" }
                effects += applyDraft(draft, now: now, offerKey: nil, traceID: tid)
            case .undo:
                if let outcomes = lastUndo {
                    state = outcomes.reversed().reduce(state) { Reducer.undo($1, in: $0) }
                    lastUndo = nil
                    line = .undone
                }
                conversation?.note("undone")
                phase = .idle
            }
            log = Array(log.suffix(6))
            return effects + startNextCall()
        }
    }

    /// "Evet": applies the draft as one utterance. If his things changed since it was simulated, it is
    /// simulated again: the same effect applies; a different one updates the card and asks again.
    private mutating func accept(now: Now, at date: Date) -> [Effect] {
        guard case .proposal(var p) = phase, var draft = p.draft else { return [] }
        if Simulator.hash(state) != draft.stateHash {
            let fresh = Simulator.simulate(draft.ops, on: state, now: now, id: draft.id, dates: dates)
            guard fresh.isClean, fresh.effect == draft.effect else {
                p.draft = fresh.isClean ? fresh : nil
                phase = .proposal(p)
                return []
            }
            draft = fresh
        }
        conversation?.note("he tapped yes; applied")
        if let id = p.traceID { trace.update(id) { $0.proposal = "accepted" } }
        return applyDraft(draft, now: now, offerKey: p.offerKey, traceID: p.traceID)
    }

    /// A call's latency (from the effect to its result) and tokens, into the utterance's record.
    private mutating func traceCall(_ id: String, path: String, usage: Usage?, pricing: Pricing, at date: Date) {
        let ms = callStartedAt.map { max(0, Int(date.timeIntervalSince($0) * 1000)) } ?? 0
        let u = usage ?? Usage()
        trace.update(id) { $0.calls.append(.init(path: path, latencyMs: ms, usage: u, costUSD: pricing.cost(u))) }
    }

    private mutating func applyDraft(_ draft: Draft, now: Now, offerKey: String?, traceID: String? = nil) -> [Effect] {
        let out = Simulator.apply(draft, to: state, now: now, dates: dates)
        if let key = offerKey { shownOffers.append(key + "@" + now.day.iso) }
        conversation?.markApplied(draft.id)
        guard !out.replayed else { phase = .idle; return [.persist] }
        let before = Set(state.things.map(\.id))
        state = out.state
        lastUndo = [out]
        if let id = traceID { lastPlacedTrace = (id, eventDate) }
        token += 1
        let added = out.state.things.map(\.id).filter { !before.contains($0) }
        phase = .placing(Placing(token: token, added: added, changed: out.applied.compactMap(\.action.target), caught: out.applied.compactMap(\.span)))
        line = .placed(PlacedSummary(out.applied))
        return [.persist, .settle(token: token, after: Self.placingSeconds)]
    }

    private mutating func closeOffer(_ p: Proposal, now: Now) {
        if let key = p.offerKey { shownOffers.append(key + "@" + now.day.iso) }
    }

    private mutating func receive(_ call: Call, _ result: InterpretResult, now: Now, at date: Date) -> [Effect] {
        if let u = result.usage { usage.record(u, at: date, pricing: fastPricing) }
        let onStage = call.heldID == stageHeldID
        var effects: [Effect] = []
        let tid = "held-\(call.heldID)"
        trace.begin(tid, words: call.transcript, at: date, versions: [PromptVersions.fast])
        traceCall(tid, path: "fast", usage: result.usage, pricing: fastPricing, at: date)
        switch result.outcome {
        case .success(let understanding):
            trace.update(tid) { r in
                r.route = understanding.route.rawValue
                r.why = understanding.why
                r.ops = Dictionary(grouping: understanding.ops, by: { $0.action.name }).mapValues(\.count)
                r.rejections += understanding.rejected.values.map(TraceLog.code)
            }
            if understanding.route == .assistant {
                // A question or a plan: the ops are dropped and the assistant takes the same words.
                toAssistant.insert(call.heldID)
                return startNextCall()
            }
            // The effect gate: a capture that would change things he did not name is asked first.
            let utterance = "held-\(call.heldID)"
            if !state.appliedUtterances.contains(utterance) {
                let draft = Simulator.simulate(understanding.ops, on: state, now: now, id: utterance)
                if draft.isClean, draft.effect.needsConsent {
                    if onStage || phase == .idle {
                        queue.remove(call.heldID)
                        if onStage { stageHeldID = nil }
                        trace.update(tid) { $0.proposal = "shown" }
                        phase = .proposal(Proposal(words: call.transcript, source: .gate, draft: draft, answers: [], offerKey: nil, traceID: tid))
                    } else {
                        queue.setAside(call.heldID)  // he is busy elsewhere; never applied without him, never lost
                    }
                    return [.persist] + startNextCall()
                }
            }
            // Applied against the state as it is now, not as it was when the call left.
            // The held id makes the batch idempotent: a retried answer is never applied twice.
            let out = Reducer.reduce(state, understanding.ops, now: now, source: call.transcript, utterance: "held-\(call.heldID)")
            trace.update(tid) { r in
                r.rejections += out.rejected.values.map(TraceLog.code)
                r.dates = TraceLog.dates(understanding.ops, questions: out.questions, now: now, resolver: dates)
            }
            if !out.applied.isEmpty, !out.replayed { lastPlacedTrace = (tid, date) }
            if out.replayed {
                // Already placed before (an offline retry): nothing changes, the words leave the queue.
                queue.remove(call.heldID)
                if onStage { phase = .idle; stageHeldID = nil }
                return [.persist] + startNextCall()
            }
            let newAsks = Self.asks(for: out, ops: understanding.ops).map { (words: call.transcript, ask: $0) }
            // Nothing could be placed and the fast path has no question of its own: the assistant takes the
            // same words and talks with him, instead of a bare "Tam anlayamadım" (decision log §53).
            let nothingPlaced = out.applied.isEmpty && newAsks.isEmpty
            let bareUnclear: Bool = { if case .unclear(nil, _)? = out.unclear { return true } else { return false } }()
            if nothingPlaced, bareUnclear || (out.unclear == nil && !out.rejected.isEmpty) {
                toAssistant.insert(call.heldID)
                return startNextCall()
            }
            if out.applied.isEmpty, newAsks.isEmpty, case .unclear(let q, let choices)? = out.unclear {
                if onStage {
                    queue.remove(call.heldID)
                    phase = .unclear(words: call.transcript, question: q, choices: choices)
                    line = .unclear(question: q)
                    stageHeldID = nil
                } else {
                    queue.setAside(call.heldID)
                }
            } else if out.applied.isEmpty, newAsks.isEmpty, !out.rejected.isEmpty {
                // Every operation was turned down by the checks: the model's own sentence may claim
                // something was added, so it is never shown. The words stay to say again or edit.
                if onStage {
                    queue.remove(call.heldID)
                    phase = .unclear(words: call.transcript, question: nil, choices: [])
                    line = .unclear(question: nil)
                    stageHeldID = nil
                } else {
                    queue.setAside(call.heldID)
                }
            } else {
                queue.remove(call.heldID)
                state = out.state
                if !out.applied.isEmpty || !newAsks.isEmpty { lastUndo = [out] }
                line = out.say.map(BotLine.said) ?? .placed(PlacedSummary(out.applied))
                asks += newAsks
                if onStage {
                    let before = Set(call.state.things.map(\.id))
                    let added = out.state.things.map(\.id).filter { !before.contains($0) }
                    let changed = out.applied.compactMap(\.action.target)
                    let placing = Placing(token: call.token, added: added, changed: changed, caught: out.applied.compactMap(\.span))
                    stageHeldID = nil
                    if newAsks.isEmpty {
                        phase = .placing(placing)
                        effects.append(.settle(token: call.token, after: Self.placingSeconds))
                    } else {
                        placingAfterAsks = placing
                        effects += nextAsk()
                    }
                } else if phase == .idle {
                    effects += nextAsk()
                }
            }
            effects.append(.persist)
            return effects + startNextCall()

        case .failure(let f):
            trace.update(tid) { $0.error = TraceLog.code(f) }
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
