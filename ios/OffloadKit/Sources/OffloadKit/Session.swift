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
    /// What the bot keeps about him ("Bildiklerim"). nil while nothing was ever kept and his switch was never
    /// touched, so a file from before it, and a file without it, are the same bytes.
    public var knows: Knows?
    /// Notifications that ask (`Asks.swift`): his switch, the one pending ask, and the record its limits need.
    /// nil while the switch was never turned on, so a file from before it, and a file without it, are the same bytes.
    public var asks: AskHistory?

    public init(state: OffloadState = .init(), queue: OfflineQueue = .init(), usage: UsageLog = .init(), line: BotLine? = nil,
                lastOpened: Date? = nil, shownOffers: [String]? = nil, trace: TraceLog? = nil, knows: Knows? = nil, asks: AskHistory? = nil) {
        self.knows = knows
        self.asks = asks
        self.state = state
        self.queue = queue
        self.usage = usage
        self.line = line
        self.lastOpened = lastOpened
        self.shownOffers = shownOffers
        self.trace = trace
    }

    /// Only the state (versioned, with migrations) must decode. Every part around it falls back to its
    /// default when a build wrote it in another shape, so his things never become unreadable with it.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        state = try c.decode(OffloadState.self, forKey: .state)
        queue = (try? c.decode(OfflineQueue.self, forKey: .queue)) ?? .init()
        // A queue that lost its counter never hands out the id of a turn already applied.
        queue.reserveIDs(through: state.appliedUtterances.compactMap { $0.hasPrefix("held-") ? Int($0.dropFirst(5)) : nil }.max() ?? 0)
        usage = (try? c.decode(UsageLog.self, forKey: .usage)) ?? .init()
        line = try? c.decode(BotLine.self, forKey: .line)
        lastOpened = try? c.decode(Date.self, forKey: .lastOpened)
        shownOffers = try? c.decode([String].self, forKey: .shownOffers)
        trace = try? c.decode(TraceLog.self, forKey: .trace)
        knows = try? c.decode(Knows.self, forKey: .knows)
        asks = try? c.decode(AskHistory.self, forKey: .asks)
    }
}

/// The slice as a pure state machine: idle → listening (partial words) → thinking → placing (undo
/// available) → idle, or the agent's answer, question or draft, or held (offline queue), or not
/// placed (words stay on the stage). Every utterance goes to the one agent (`Agent`), which acts
/// through tools on a working copy; the Session applies what the turn did to the real state as one
/// undoable, idempotent step. It never reads a clock or does I/O: every event carries its time and
/// every side effect is returned for the caller to run. Turns run one at a time, oldest held words first.
public struct Session: Sendable {
    public enum Phase: Hashable, Sendable {
        case idle
        case listening(words: String)
        case thinking(words: String)
        case placing(Placing)
        /// The last resort: the turn ended with nothing changed and nothing to say. The words stay to say again.
        case unclear(words: String, question: String?, choices: [String])
        /// Kept in the queue; placed when the call can go through.
        case held(words: String, reason: InterpretFailure)
        /// Could not be handled as said; the words stay on the stage to say again or edit.
        case notPlaced(words: String, reason: InterpretFailure)
        /// A change to agree to: the agent's one line, the effect rows, Evet / Hayır / say something else.
        case proposal(Proposal)
        /// The agent's answer, or its one question with ready answers.
        case assistant(AssistantTurn)
    }

    public struct Proposal: Hashable, Sendable {
        public enum Source: Hashable, Sendable {
            /// The agent's own line; nil when code made the proposal from a held draft
            /// (`AgentConfig.proposeHeld`): the app's own line stands in.
            case assistant(line: String?)
            /// The quiet line on opening.
            case offer(Offer.Kind)
        }
        public var words: String
        public var source: Source
        /// nil for an offer with no ready move: only "Kalsın" and "say something else".
        public var draft: Draft?
        /// The agent's named answers, kept for the app; Evet and Hayır are always there.
        public var answers: [String]
        var offerKey: String?
        /// The trace record this proposal belongs to.
        var traceID: String?
    }

    public struct AssistantTurn: Hashable, Sendable {
        public var words: String
        /// The agent's words (never nil now; the type is kept for the app).
        public var text: String?
        /// Ready answers to a question (empty for a plain reply).
        public var answers: [String]
    }

    /// One line of the short conversation shown above the stage (the app shows the last two).
    public struct LogLine: Hashable, Sendable {
        public var fromUser: Bool
        public var text: String?
    }

    /// One agent turn to run: his words, the conversation so far, his things, and what an undo would take back.
    public struct AssistCall: Hashable, Sendable {
        public var token: Int
        public var heldID: Int
        public var words: String
        public var conversation: Conversation
        public var state: OffloadState
        /// When the words were said.
        public var now: Now
        /// Everything the last turn applied (empty when there is nothing to undo).
        public var undo: [Outcome] = []
        /// What the bot keeps about him as the turn starts, and what the last turn did to it (for the `undo`
        /// tool). Read by the agent only with `AgentConfig.memory`.
        public var knows = Knows()
        public var knowsUndo: [Knows.Change] = []
        /// The id the turn is applied under; applying it twice changes nothing.
        public var utterance: String { "held-\(heldID)" }

        /// True when `early`, a call from `Session.preview`, asked the model exactly what this call asks: the
        /// same words under the same held id, over the same conversation, things and undo, on the same day.
        /// Its result can then be given to the session as this call's result. The token and the second it was
        /// made in may differ.
        public func isAnswered(by early: AssistCall) -> Bool {
            heldID == early.heldID && words == early.words && conversation == early.conversation
                && state == early.state && undo == early.undo && now.day == early.now.day
                && knows == early.knows && knowsUndo == early.knowsUndo
        }
    }

    /// Everything the last turn (or tap, or accepted draft) changed, one row per thing: added, closed,
    /// dropped, reopened, moved (from, to), deadline (from, to), a work's shares, or edited. The app can
    /// show each one. `rows` is empty when the turn changed nothing.
    public struct Changes: Hashable, Sendable {
        /// The turn's id ("held-12"), a draft id, or "tap".
        public var utterance: String
        public var rows: [EffectRow]
        /// The turn first took back the change before it.
        public var undid = false
        /// What the turn kept, corrected or forgot about him, in order: the app shows one line for each
        /// ("Aklımda tutuyorum: ...", "Düzelttim: ...", "Unuttum: ..."), the first two with "Unut". A fact he
        /// then forgets leaves this list. Always empty without `AgentConfig.memory`.
        public var kept: [Knows.Change] = []
        public var changedNothing: Bool { rows.isEmpty && !undid && kept.isEmpty }
    }

    public struct Placing: Hashable, Sendable {
        public var token: Int
        public var added: [ThingID]
        public var changed: [ThingID]
        /// The words each applied action came from, as said (the tools' optional `span`), in order.
        /// The stage lights these in the transcript while it places; empty when the agent sent none.
        public var caught: [String] = []
    }

    /// A thing placed by a button instead of by words (the first run's fixed choices): what an `add` takes,
    /// with its day counted from the event's date. Nothing about it is heard or said.
    public struct ReadyThing: Hashable, Sendable {
        public enum On: Hashable, Sendable {
            /// Waits with no day, as an add with no day does.
            case noDay
            /// A clock time on the day this many days after the event's date (0 = today, 1 = tomorrow).
            case day(Int, hour: Int, minute: Int)
        }
        public var title: String
        public var kind: Kind
        /// nil is what an add with no area gets.
        public var area: Area?
        public var on: On

        public init(_ title: String, kind: Kind = .thing, area: Area? = nil, on: On = .noDay) {
            self.title = title
            self.kind = kind
            self.area = area
            self.on = on
        }

        /// The same op the `add` tool makes; nil for a time that does not exist (25:00).
        func op(from today: Day) -> Op? {
            var when = When.none
            if case .day(let offset, let hour, let minute) = on {
                guard let time = ClockTime(hour: hour, minute: minute) else { return nil }
                when = .time(today.adding(days: offset), time)
            }
            return Op(.add(NewThing(title: title, kind: kind, area: area, when: when)))
        }
    }

    public enum Event: Hashable, Sendable {
        /// The app opened or came back: re-plan works for today, retry held words.
        case appeared
        /// Try held words again (network came back, a key was entered).
        case retryHeld
        /// `voice: false` is the typed path.
        case startListening(voice: Bool)
        case words(String)
        case finish(String)
        case cancel
        case settled(token: Int)
        /// "Geri al": takes back everything the last turn (or tap) applied, as one step.
        case undo
        /// A choice in a thing's pop.
        case choose(ThingID, Action)
        /// A ready answer tapped under the agent's question: goes to the agent as his next words.
        case answer(String)
        case assisted(token: Int, AssistResult)
        /// "Evet" on a proposal card: applies its draft as one undoable step.
        case accept
        /// "Hayır": nothing changes.
        case decline
        case dismiss
        case eraseAll
        /// His own hand on what the bot keeps about him: the page's add, forget, forget all and switch, and
        /// "Unut" on the stage line. Never part of a turn's undo; the bot is told once, with his next words.
        case knows(Knows.Edit)
        /// A cache warm-up went through (`Agent.warm` returned `.sent`): its cost joins the usage meter like
        /// any request's. Nothing else changes: no phase, no words, no conversation, no trace record.
        case warmed(Usage)
        /// "Sana sorabilirim", his switch for notifications that ask (off until he turns it on). Turning it
        /// off and on again brings back a kind that had gone quiet.
        case asking(Bool)
        /// The reminder page's settings, given after every launch and whenever they change: asks are planned
        /// only while reminders are on. Not stored; until it is sent, nothing is asked.
        case reminders(ReminderSettings)
        /// "Sonra" on a thing's reminder: it got its answer, so that thing is not asked about this evening.
        case remindedLater(ThingID)
        /// A button of an ask, tapped on the notification (in the background, after unlock). Applied once,
        /// and only if the ask is the pending one and still says what is true; otherwise nothing changes.
        /// Never send `.appeared` for a background answer: the app did not open.
        case askAnswered(id: String, AskAction)
        /// Places ready things with no request (no key, no network), as one undoable step that ends like a
        /// spoken turn's adds: `.placing`, `lastChanges`, `.persist` and `.settle`. `say` becomes the line;
        /// nil leaves no line at all. Only when idle, and all or nothing: otherwise, or with an id that is
        /// already applied, nothing changes and there are no effects. Nothing joins the conversation, the
        /// short log, the trace or the usage meter.
        case placeReady(id: String, [ReadyThing], say: String?)
    }

    public enum Effect: Hashable, Sendable {
        case startSpeech
        case stopSpeech
        /// Run one agent turn (`Agent.turn`) and send `.assisted`.
        case assist(AssistCall)
        case persist
        /// Send `.settled(token)` after this many seconds.
        case settle(token: Int, after: TimeInterval)
        /// Remove every stored file (and the key).
        case erase
        /// Send `.retryHeld` after this many seconds: the one automatic retry of held words after a
        /// failure that may pass soon (timeout, server error, overloaded, rate limited). Sending it late,
        /// twice or not at all is harmless; the next `.appeared` retries anyway.
        case retryHeld(after: TimeInterval)
    }

    public static let placingSeconds: TimeInterval = 2.6
    /// The back-off before the automatic retry of held words.
    public static let retryBackOff: TimeInterval = 5
    /// A rate limit that asks for a longer wait than this is left to the next `.appeared`.
    public static let retryBackOffMax: TimeInterval = 60

    /// How long to wait before the automatic retry; nil for failures that waiting does not cure
    /// (no network, no key, a rejected key, a spend limit: those retry on `.appeared` or `.retryHeld`).
    static func retryDelay(_ f: InterpretFailure) -> TimeInterval? {
        switch f {
        case .timeout, .server, .overloaded: return retryBackOff
        case .rateLimited(let after):
            let wait = max(retryBackOff, after ?? 0)
            return wait <= retryBackOffMax ? wait : nil
        case .noKey, .offline, .keyRejected, .spendLimit, .badRequest, .refusal, .truncated, .malformed: return nil
        }
    }

    public private(set) var state: OffloadState
    public private(set) var queue: OfflineQueue
    /// The usage meter. It can live outside the snapshot: see `init(_:usage:trace:)`.
    public private(set) var usage: UsageLog
    public private(set) var phase: Phase = .idle
    /// The bot's one line.
    public private(set) var line: BotLine?
    /// Everything one turn (or one tap) changed, undone together.
    private var lastUndo: [Outcome]? {
        didSet {
            // What a turn did to the facts is part of the same step: a new step, or none, leaves none of it.
            lastKept = []
            undoIsOfAsk = false
            guard lastUndo != nil else { undoExpiresAt = nil; return }
            let window = eventDate.addingTimeInterval(TraceLog.undoWindow)
            // Never into the next day: the last instant before local midnight at the latest.
            let midnight = calendar.date(Now(eventDate, calendar: calendar).day.adding(days: 1), ClockTime(hour: 0, minute: 0)!)
            undoExpiresAt = min(window, midnight.map { $0.addingTimeInterval(-0.001) } ?? window)
        }
    }
    /// What the step in `lastUndo` kept, corrected or forgot about him: taken back with it. A turn that
    /// changed only this leaves `lastUndo` empty but not nil, so "Geri al" is there for it too.
    private var lastKept: [Knows.Change] = []
    /// What the bot keeps about him ("Bildiklerim"): changed by a turn's `keep` and `forget`, and by `.knows`.
    public private(set) var knows: Knows
    /// Undo is for the moment after a placing, and never crosses midnight: after this time `.undo`
    /// takes nothing back (nil when there is nothing to undo). `canUndo` turns false with the first event after it.
    public private(set) var undoExpiresAt: Date?
    /// What the last turn, tap or accepted draft changed, thing by thing (nil before the first one, and after an undo).
    public private(set) var lastChanges: Changes?
    /// Reads his date words (Turkish with English words); used when a draft is applied.
    public var dates: any DateResolver = TableDateResolver(.mixed)
    public private(set) var assistInFlight: AssistCall?
    /// The agent's memory of this talk. Not persisted: after a restart a new conversation starts.
    public private(set) var conversation: Conversation?
    /// The short conversation, newest last.
    public private(set) var log: [LogLine] = []
    private var lastOpened: Date?
    private var shownOffers: [String] = []
    /// Notifications that ask: the switch, the pending ask, the limits' record (`Asks.swift`).
    private var asks: AskHistory
    /// Off until the app sends `.reminders`: a Session that was never told asks nothing.
    private var reminderSettings = ReminderSettings(enabled: false)
    /// True while `lastUndo` holds the inverse of an answer given from a notification.
    private var undoIsOfAsk = false
    /// The one ask the app should have scheduled (id, fire time, line, the two actions), or the one that
    /// fired and waits; nil when there is none. Read it after every `.persist`: remove any other ask
    /// request, and add this one if its `fireDate` is still ahead.
    public var ask: PlannedAsk? { asks.pending }
    /// "Sana sorabilirim" as stored.
    public var asking: Bool { asks.on }
    /// The one line about an answer given from a notification, from the first open after it until his
    /// next change or the next day. nil before that open: a background answer shows nothing by itself.
    public var askNotice: AskNotice? { asks.notice.flatMap { $0.shownOn == nil ? nil : $0 } }
    /// "Geri al" beside `askNotice`: the plain `.undo` takes the answer back, until midnight or his next change.
    public var canUndoAsk: Bool { undoIsOfAsk && lastUndo != nil }
    /// Pricing of the agent's model, for the usage log and the trace.
    public var pricing: Pricing = ModelConfig.testing.agent.pricing
    /// The on-device trace of how utterances were handled (no words unless `setTraceStoresText(true)`).
    public private(set) var trace: TraceLog
    private var eventDate = Date(timeIntervalSince1970: 0)
    private var callStartedAt: Date?
    /// The last placing, for "undone soon after".
    private var lastPlacedTrace: (id: String, at: Date)?
    /// The held words the stage is waiting for.
    private var stageHeldID: Int?
    /// One automatic retry, never a loop: spent by the retry it asks for, and given back only by new
    /// words, by `.appeared` or by a turn that went through.
    private var mayRetrySoon = true
    private var token = 0
    /// Turn tokens are unique in the process, not per Session: the app replaces its Session (erase, a
    /// sample day) while a turn may be in flight, and that turn's late answer must match no later call.
    private final class Tokens: @unchecked Sendable {
        private let lock = NSLock()
        private var last = 0
        func next() -> Int { lock.withLock { last += 1; return last } }
    }
    private static let tokens = Tokens()
    /// The device's clock: `Calendar.offload(in: <device zone>)`, set by the app before every event so a
    /// zone change takes effect with the next one. Istanbul when nothing is passed. It decides "now" and
    /// midnight; stored days and times have no zone and never move with it. Kept through "erase everything".
    public var calendar: Calendar = .offload
    /// The prompt version the agent sends, for the trace: set it with the agent's config
    /// (`PromptVersions.agent(reminders: config.reminders, memory: config.memory, relations: config.relations)`). The default matches `AgentConfig()`.
    public var promptVersion = PromptVersions.agent(reminders: AgentConfig().reminders, memory: AgentConfig().memory, relations: AgentConfig().relations)

    /// `usage` and `trace`, when given, replace the snapshot's own: the app can keep the meter and the
    /// trace in a file of their own (one that outlives sample days and reinstalls) and hand them to
    /// every Session it makes. Read them back from `usage` and `trace` after each `.persist`.
    public init(_ snapshot: Snapshot = .init(), usage: UsageLog? = nil, trace: TraceLog? = nil) {
        state = snapshot.state
        queue = snapshot.queue
        self.usage = usage ?? snapshot.usage
        line = snapshot.line
        lastOpened = snapshot.lastOpened
        shownOffers = snapshot.shownOffers ?? []
        self.trace = trace ?? snapshot.trace ?? TraceLog()
        knows = snapshot.knows ?? Knows()
        asks = snapshot.asks ?? AskHistory()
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
                 trace: trace.records.isEmpty ? nil : trace, knows: knows == Knows() ? nil : knows, asks: asks == AskHistory() ? nil : asks)
    }
    public var canUndo: Bool { lastUndo != nil }

    public mutating func handle(_ event: Event, at date: Date) -> [Effect] {
        let before = state
        let effects = run(event, at: date)
        // Everything that is saved may have changed what there is to ask: the pending ask follows it.
        guard effects.contains(.persist) else { return effects }
        switch event {
        case .appeared, .askAnswered, .asking, .remindedLater: break
        // His next change ends the line about a notification's answer (its "Geri al" went with `lastUndo`).
        default: if asks.notice != nil, state != before { asks.notice = nil }
        }
        replanAsk(at: date)
        return effects
    }

    private mutating func run(_ event: Event, at date: Date) -> [Effect] {
        let now = Now(date, calendar: calendar)
        eventDate = date
        if let until = undoExpiresAt, date > until { lastUndo = nil }
        switch event {
        case .appeared:
            state = Reducer.settle(state, now: now)
            let seen = lastOpened.map { Now($0, calendar: calendar) }
            lastOpened = date
            mayRetrySoon = true
            shownOffers = shownOffers.filter { $0.hasSuffix(now.day.iso) }
            openAsks(now: now)
            // A full day he already answered about from a notification, yes or no, is not asked about again here.
            if phase == .idle, let offer = Offers.first(state, now: now, lastSeen: seen), !shownOffers.contains(offer.key + "@" + now.day.iso),
               !(offer.kind.isDayDoesNotFit && asks.answeredFull(offer.day)) {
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
                // Leaving a held stage: its words are placed quietly when their turn goes through.
                stageHeldID = nil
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

        case .assisted(let t, let result):
            guard let call = assistInFlight, call.token == t else { return [] }
            assistInFlight = nil
            return receive(call, result, at: date)

        case .accept:
            return accept(now: now, at: date)

        case .decline:
            guard case .proposal(let p) = phase else { return [] }
            if case .assistant = p.source {
                conversation?.note("he tapped no on the draft; nothing changed")
                conversation?.clearShown()
            }
            if let id = p.traceID { trace.update(id) { $0.proposal = "declined" } }
            closeOffer(p, now: now)
            lastUndo = nil
            phase = .idle
            return [.persist]

        case .cancel:
            switch phase {
            case .listening:
                lastUndo = nil
                phase = .idle
                return [.stopSpeech]
            case .thinking:
                // The words are already held; the turn still runs, quietly.
                lastUndo = nil
                stageHeldID = nil
                phase = .idle
                return []
            default: return []
            }

        case .settled(let t):
            if case .placing(let p) = phase, p.token == t { phase = .idle }
            return []

        case .undo:
            guard let outcomes = lastUndo else { return [] }
            let facts = lastKept
            state = outcomes.reversed().reduce(state) { Reducer.undo($1, in: $0) }
            for c in facts.reversed() { knows.revert(c) }
            lastUndo = nil
            lastChanges = nil
            conversation?.note("he tapped undo; everything the last change did was taken back")
            if !facts.isEmpty { conversation?.noteKnows("what your last turn kept or forgot about him was taken back with it") }
            if let last = lastPlacedTrace, date.timeIntervalSince(last.at) <= TraceLog.undoWindow {
                trace.update(last.id) { $0.undoneAfter = date.timeIntervalSince(last.at) }
            }
            lastPlacedTrace = nil
            line = .undone
            if case .placing = phase { phase = .idle }
            return [.persist]

        case .choose(let id, let action):
            guard action.target == id else { return [] }
            let out = Reducer.reduce(state, [Op(action)], now: now)
            guard !out.applied.isEmpty else { return [] }
            lastChanges = Changes(utterance: "tap", rows: Simulator.rows(from: state, to: out.state, today: now.day))
            state = out.state
            lastUndo = [out]
            lastPlacedTrace = nil
            line = .placed(PlacedSummary(out.applied))
            return [.persist]

        case .answer(let choice):
            switch phase {
            case .assistant, .unclear: return submit(choice, at: date)
            default: return []
            }

        case .dismiss:
            switch phase {
            case .held, .notPlaced, .unclear, .assistant:
                stageHeldID = nil
                phase = .idle
                return []
            case .proposal:
                return handle(.decline, at: date)
            default: return []
            }

        case .eraseAll:
            // Held ids go on after an erase: a turn still in flight keeps its own id to itself.
            let lastID = queue.lastID, calendar = calendar, reminderSettings = reminderSettings
            self = Session()
            queue.reserveIDs(through: lastID)
            self.calendar = calendar
            self.reminderSettings = reminderSettings
            return [.erase]

        case .knows(let edit):
            switch edit {
            case .add(let text, let kind):
                guard case .success(let change) = knows.keeping(kind, text, on: now.day), knows.apply(change) else { return [] }
                conversation?.noteKnows("he added \(change.fact.id) to Bildiklerim himself (\(kind.rawValue): \(change.fact.text))")
            case .forget(let ids):
                let gone = knows.facts.filter { ids.contains($0.id) }
                guard !gone.isEmpty else { return [] }
                for f in gone { knows.apply(.forgot(f)) }
                // The stage line of a fact he just forgot goes with it.
                lastChanges?.kept.removeAll { ids.contains($0.fact.id) }
                conversation?.noteKnows("he deleted \(gone.map(\.id).joined(separator: ", ")) from Bildiklerim")
            case .forgetAll:
                guard !knows.facts.isEmpty else { return [] }
                knows.forgetAll()
                lastChanges?.kept = []
                conversation?.noteKnows("he deleted everything from Bildiklerim; you keep nothing about him now")
            case .turn(let on):
                guard knows.on != on else { return [] }
                knows.on = on
                conversation?.noteKnows(on ? "he turned keeping on again; " + knows.block
                                           : "he turned keeping off: keep nothing, and treat what you kept about him as unknown")
            }
            return [.persist]

        case .warmed(let u):
            usage.record(u, at: date, pricing: pricing)
            return [.persist]

        case .asking(let on):
            guard asks.on != on else { return [] }
            asks.on = on
            asks.quiet = [:]
            if !on {
                // One that already fired still counts for "one a day" and "one per thing"; one that did not is withdrawn.
                if let p = asks.pending, p.fired(now) { asks.sent.append(.init(day: p.day, kind: p.kind, thing: p.thing)) }
                asks.pending = nil
            }
            return [.persist]

        case .reminders(let settings):
            reminderSettings = settings
            let was = asks.pending
            replanAsk(at: date)
            return asks.pending == was ? [] : [.persist]

        case .remindedLater(let id):
            guard asks.on else { return [] }
            asks.snoozed.append(.init(thing: id, day: now.day, time: now.time))
            return [.persist]

        case .askAnswered(let id, let action):
            // A second delivery, an old notification, a button of another kind, or the switch turned off
            // since: nothing changes and nothing is said.
            guard asks.on, let ask = asks.pending, ask.id == id, ask.actions.contains(action) else { return [] }
            asks.pending = nil
            var sent = AskHistory.Sent(day: ask.day, kind: ask.kind, thing: ask.thing, answer: .declined)
            if action == .leave {
                asks.quiet[ask.kind.rawValue, default: 0] += 1
                asks.sent.append(sent)
                return [.persist]
            }
            // Time alone is settled first, as on an open, so what is stored for "Geri al" is his thing only.
            let settled = Reducer.settle(state, now: now)
            // The utterance id makes it idempotent in the state itself, beside the pending record.
            let out = AskPlan.ops(for: action, of: ask, in: settled, now: now).map {
                Reducer.reduce(settled, $0, now: now, utterance: "ask-" + id, dates: dates)
            }
            guard let out, !out.replayed, out.rejected.isEmpty, !out.applied.isEmpty else {
                // He answered, so it is not silence: the run of quiet asks is left as it is.
                sent.answer = .stale
                asks.sent.append(sent)
                asks.notice = AskNotice(id: id, result: .stale, title: ask.title, day: now.day)
                return [.persist]
            }
            state = out.state
            // Whatever could be undone before is no longer the last change; this one's undo waits for the open.
            lastUndo = nil
            lastChanges = nil
            sent.answer = .applied
            asks.sent.append(sent)
            asks.quiet[ask.kind.rawValue] = nil
            asks.notice = AskNotice(id: id, result: action == .close ? .closed : .moved, title: ask.title, day: now.day,
                                    before: out.undos.flatMap(\.before))
            return [.persist]

        case .placeReady(let id, let things, let say):
            guard phase == .idle else { return [] }
            let ops = things.compactMap { $0.op(from: now.day) }
            guard ops.count == things.count else { return [] }
            // The id is kept in the state itself, as a turn's is: a second delivery is a replay, also after a relaunch.
            let tid = "ready-" + id
            let out = Reducer.reduce(state, ops, now: now, utterance: tid, dates: dates)
            guard !out.replayed, out.rejected.isEmpty, !out.applied.isEmpty else { return [] }
            let before = Set(state.things.map(\.id))
            lastChanges = Changes(utterance: tid, rows: Simulator.rows(from: state, to: out.state, today: now.day))
            state = out.state
            lastUndo = [out]
            lastPlacedTrace = nil
            token = Self.tokens.next()
            phase = .placing(Placing(token: token, added: out.state.things.map(\.id).filter { !before.contains($0) }, changed: []))
            // No summary stands in for a missing line here: nil is no line.
            line = say.map(BotLine.said)
            return [.persist, .settle(token: token, after: Self.placingSeconds)]
        }
    }

    // MARK: - Notifications that ask

    /// The pending ask follows the state: withdrawn, replaced or planned, until it fires. One that fired
    /// stays as it is until he answers or opens the app.
    private mutating func replanAsk(at date: Date) {
        guard asks.on else { return }
        let now = Now(date, calendar: calendar)
        if let p = asks.pending, p.fired(now) { return }
        asks.pending = AskPlan.plan(state, now: now, history: asks, reminders: reminderSettings, shownOffers: shownOffers, calendar: calendar)
    }

    /// On an open: an ask that fired and got no answer ends here, leaving only its counts; the line
    /// about an answered one is shown, with "Geri al" while it is still the day of the answer.
    private mutating func openAsks(now: Now) {
        asks.snoozed.removeAll { $0.day != now.day }
        if let p = asks.pending, p.fired(now) {
            asks.sent.append(.init(day: p.day, kind: p.kind, thing: p.thing))
            asks.quiet[p.kind.rawValue, default: 0] += 1
            asks.pending = nil
        }
        guard var notice = asks.notice else { return }
        if let shown = notice.shownOn, shown < now.day {
            asks.notice = nil
            return
        }
        notice.shownOn = notice.shownOn ?? now.day
        asks.notice = notice
        guard notice.result != .stale, notice.day == now.day, !undoIsOfAsk else { return }
        // The undo is made again from the stored things (an `Outcome` is not stored), and held for the
        // rest of the day instead of the moment after a placing; it never crosses midnight.
        lastUndo = [Reducer.restoring(notice.before, utterance: "ask-" + notice.id, in: state)]
        if let midnight = calendar.date(now.day.adding(days: 1), ClockTime(hour: 0, minute: 0)!) { undoExpiresAt = midnight.addingTimeInterval(-0.001) }
        undoIsOfAsk = true
    }

    /// The turn `.finish(words)` would start at this moment, without starting it: the session does not change.
    /// For sending early while he may still be speaking (speed ladder, rung d): the app runs this call when he
    /// has been silent for a short while, discards it if he goes on, and when the real `.finish` comes and its
    /// call `isAnswered(by:)` this one, gives the early result instead of asking again. nil when `.finish`
    /// would not start a turn now (nothing said, a turn in flight, words already waiting).
    public func preview(_ words: String, at date: Date) -> AssistCall? {
        var copy = self
        for e in copy.handle(.finish(words), at: date) {
            if case .assist(let call) = e { return call }
        }
        return nil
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
        mayRetrySoon = true
        trace.begin("held-\(item.id)", words: words, at: date, versions: [promptVersion])
        phase = .thinking(words: words)
        return [.persist] + startNextCall()
    }

    private mutating func startNextCall() -> [Effect] {
        guard assistInFlight == nil, let item = queue.first else { return [] }
        if state.appliedUtterances.contains("held-\(item.id)") {
            // Already applied before (the app closed between applying and clearing the queue): never twice.
            queue.remove(item.id)
            if item.id == stageHeldID { stageHeldID = nil; phase = .idle }
            return [.persist] + startNextCall()
        }
        token = Self.tokens.next()
        queue.markAttempt(item.id)
        callStartedAt = eventDate
        let now = Now(item.saidAt, calendar: calendar)
        if conversation.map({ $0.isStale(at: item.saidAt, day: now.day) }) ?? true {
            // Held ids are persisted and only grow, so conversation and draft ids never repeat.
            conversation = Conversation(id: "a\(item.id)")
            log = []
        }
        let call = AssistCall(token: token, heldID: item.id, words: item.text, conversation: conversation!, state: state, now: now, undo: lastUndo ?? [],
                              knows: knows, knowsUndo: lastKept)
        assistInFlight = call
        return [.assist(call)]
    }

    /// One turn came back. A failure changes nothing (the conversation is not adopted either, so the
    /// same words run again from the start). A success is applied as one step under the held id.
    private mutating func receive(_ call: AssistCall, _ result: AssistResult, at date: Date) -> [Effect] {
        for u in result.usage { usage.record(u, at: date, pricing: pricing) }
        let tid = call.utterance
        trace.begin(tid, words: call.words, at: date, versions: [promptVersion])
        // One latency for the whole turn, shared out over its requests; tokens per request.
        let turnMs = callStartedAt.map { max(0, Int(date.timeIntervalSince($0) * 1000)) } ?? 0
        for (k, u) in result.usage.enumerated() {
            let ms = turnMs / result.usage.count + (k == 0 ? turnMs % result.usage.count : 0)
            trace.update(tid) { $0.calls.append(.init(path: "agent", latencyMs: ms, usage: u, costUSD: pricing.cost(u))) }
        }
        trace.update(tid) { r in
            r.route = "agent"
            r.rejections += result.toolErrors
            r.tools = result.tools
            r.model = result.model
            r.effort = result.effort
        }
        let onStage = call.heldID == stageHeldID
        let end: TurnEnd
        switch result.outcome {
        case .failure(let f):
            trace.update(tid) { $0.error = TraceLog.code(f) }
            switch f.policy {
            case .hold:
                // Stays in the queue; the next try comes with `.appeared` or `.retryHeld`.
                // Turns run oldest first and nothing runs after a hold, so words the stage waits for behind
                // this item are held by the same failure: the stage never thinks with no call in flight.
                // The stage keeps its item through the hold (until he dismisses it or speaks again): a retry
                // while it is still open places, asks or proposes on the stage instead of behind it.
                if stageHeldID != nil {
                    switch phase {
                    case .thinking(let words), .held(let words, _): phase = .held(words: words, reason: f)
                    default: break
                    }
                }
                line = .failure(f)
                guard mayRetrySoon, let after = Self.retryDelay(f) else { return [.persist] }
                mayRetrySoon = false
                return [.persist, .retryHeld(after: after)]
            case .keepOnStage:
                queue.setAside(call.heldID)
                if onStage { phase = .notPlaced(words: call.words, reason: f); line = .failure(f); stageHeldID = nil }
                return [.persist] + startNextCall()
            }
        case .success(let e): end = e
        }

        queue.remove(call.heldID)
        mayRetrySoon = true
        if onStage { stageHeldID = nil }
        var undone = false
        // The undo the agent used is the one it saw. If the last change is another one by now (a tap
        // while it worked), nothing is taken back, and what the turn built on that undo is not applied.
        let undoMissed = result.undid && (lastUndo != call.undo || lastKept != call.knowsUndo)
        if result.undid, !undoMissed, let outcomes = lastUndo {
            let facts = lastKept
            state = outcomes.reversed().reduce(state) { Reducer.undo($1, in: $0) }
            for c in facts.reversed() { knows.revert(c) }
            lastUndo = nil
            lastPlacedTrace = nil
            undone = true
        }
        let before = Set(state.things.map(\.id))
        let out = Reducer.reduce(state, undoMissed ? [] : result.applied, now: call.now, source: call.words, utterance: tid, dates: dates)
        if out.replayed {
            if onStage { phase = .idle }
            return [.persist] + startNextCall()
        }
        // What the turn kept or forgot about him, applied to the real list. A change that no longer fits
        // (he changed the list on the page while the turn ran) is left out.
        var kept: [Knows.Change] = []
        for c in undoMissed ? [] : result.kept where knows.apply(c) { kept.append(c) }
        let factsMissed = kept.count != result.kept.count
        lastChanges = Changes(utterance: tid, rows: Simulator.rows(from: state, to: out.state, today: call.now.day), undid: undone, kept: kept)
        conversation = result.conversation
        conversation?.lastActivity = date
        state = out.state
        if !out.applied.isEmpty {
            lastUndo = [out]
            lastPlacedTrace = (tid, date)
        } else if !kept.isEmpty {
            // Only facts changed: the step holds no outcome, and "Geri al" still takes it back.
            lastUndo = []
        } else if (lastUndo ?? []) == call.undo {
            // A turn that applied nothing ends the moment for undo (unless he changed something by touch meanwhile).
            lastUndo = nil
        }
        if !kept.isEmpty { lastKept = kept }
        // His things changed under the turn (a tap while it ran) and an action no longer applied:
        // the agent's sentence may claim it, so the code's own summary stands in.
        let diverged = !out.rejected.isEmpty || undoMissed || factsMissed
        if factsMissed { conversation?.noteKnows("what you keep about him changed while you worked; not everything you kept or forgot was applied") }
        trace.update(tid) { r in
            r.ops = Dictionary(grouping: out.applied, by: { $0.action.name }).mapValues(\.count)
            r.rejections += out.rejected.values.map(TraceLog.code)
            if undone { r.ops["undo"] = 1 }
        }
        if !out.rejected.isEmpty || undoMissed { conversation?.note("his things changed while you worked; not everything you did was applied. Read the view.") }
        let added = out.state.things.map(\.id).filter { !before.contains($0) }
        var changed: [ThingID] = []
        for id in out.applied.compactMap(\.action.target) where !changed.contains(id) { changed.append(id) }
        let placing = Placing(token: call.token, added: added, changed: changed, caught: out.applied.compactMap(\.span))
        let summary = BotLine.placed(PlacedSummary(out.applied))

        log.append(LogLine(fromUser: true, text: call.words))
        var effects: [Effect] = [.persist]
        switch end {
        case .proposal(let draft, let l, let answers):
            log.append(LogLine(fromUser: false, text: l))
            guard onStage || phase == .idle else {
                conversation?.note("your draft was not shown: he was busy elsewhere")
                conversation?.clearShown()
                break
            }
            trace.update(tid) { $0.proposal = "shown" }
            if !out.applied.isEmpty { line = summary }
            phase = .proposal(Proposal(words: call.words, source: .assistant(line: l), draft: draft, answers: answers, offerKey: nil, traceID: tid))
        case .ask(let q, let answers):
            log.append(LogLine(fromUser: false, text: q))
            guard onStage || phase == .idle else {
                conversation?.note("your question was not shown: he was busy elsewhere")
                break
            }
            if !out.applied.isEmpty { line = summary }
            phase = .assistant(AssistantTurn(words: call.words, text: q, answers: answers))
        case .reply(let said):
            let text = diverged ? nil : said
            log.append(LogLine(fromUser: false, text: text))
            // A fact kept or forgotten is something the turn did: the stage shows it like a placing, with the
            // app's own line for each change (`lastChanges.kept`) and "Geri al".
            if !out.applied.isEmpty || !kept.isEmpty {
                line = text.map(BotLine.said) ?? summary
                if onStage {
                    phase = .placing(placing)
                    effects.append(.settle(token: call.token, after: Self.placingSeconds))
                }
            } else if undone {
                line = text.map(BotLine.said) ?? .undone
                if onStage { phase = .idle }
            } else if let text {
                line = .said(text)
                if onStage { phase = .assistant(AssistantTurn(words: call.words, text: text, answers: [])) }
            } else if onStage {
                // Nothing changed and nothing to show: the words stay on the stage.
                phase = .unclear(words: call.words, question: nil, choices: [])
                line = .unclear(question: nil)
            }
        }
        log = Array(log.suffix(6))
        return effects + startNextCall()
    }

    /// "Evet": applies the draft as one step. If his things changed since it was simulated, it is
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
        if case .assistant = p.source {
            conversation?.note("he tapped yes on the draft; it was applied")
            conversation?.clearShown()
        }
        if let id = p.traceID { trace.update(id) { $0.proposal = "accepted" } }
        let out = Simulator.apply(draft, to: state, now: now, dates: dates)
        if let key = p.offerKey { shownOffers.append(key + "@" + now.day.iso) }
        guard !out.replayed else { phase = .idle; return [.persist] }
        let before = Set(state.things.map(\.id))
        lastChanges = Changes(utterance: draft.id, rows: Simulator.rows(from: state, to: out.state, today: now.day))
        state = out.state
        lastUndo = [out]
        if let id = p.traceID { lastPlacedTrace = (id, date) }
        token = Self.tokens.next()
        let added = out.state.things.map(\.id).filter { !before.contains($0) }
        phase = .placing(Placing(token: token, added: added, changed: out.applied.compactMap(\.action.target), caught: out.applied.compactMap(\.span)))
        line = .placed(PlacedSummary(out.applied))
        return [.persist, .settle(token: token, after: Self.placingSeconds)]
    }

    private mutating func closeOffer(_ p: Proposal, now: Now) {
        if let key = p.offerKey { shownOffers.append(key + "@" + now.day.iso) }
    }
}
