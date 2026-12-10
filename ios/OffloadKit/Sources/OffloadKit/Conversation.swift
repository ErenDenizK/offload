import Foundation
import OffloadCore

/// How an agent turn ends: its final words, one question, or a draft to agree to.
public enum TurnEnd: Hashable, Sendable {
    /// nil only past the step limit, when the last words could not be shown: the app's own line stands in.
    case reply(String?)
    case ask(question: String, answers: [String])
    /// `line` is nil when code ended the turn on a held draft (`AgentConfig.proposeHeld`): the app's own
    /// line stands in, over the effect rows it draws from the draft.
    case proposal(Draft, line: String?, answers: [String])
}

/// The agent's conversation as pure data: the append-only messages (his words, the tool calls and
/// their results, the replies), the drafts code minted, and the turn in progress with its working
/// copy of his things. No clock, no I/O: `Agent` drives it with a transport.
public struct Conversation: Hashable, Sendable {
    /// The window: a conversation ends after this many turns, after ten silent minutes, or at midnight.
    public static let maxTurns = 16
    public static let idleSeconds: TimeInterval = 600
    /// Close matches listed with an error.
    static let maxMatches = 6

    /// A prefix unique per conversation.
    public let id: String
    public private(set) var messages: [JSONValue] = []
    public private(set) var drafts: [String: Draft] = [:]
    /// The draft on his screen, and whether he has spoken since it was shown.
    public private(set) var shownDraft: String?
    private var spokeSinceShown = false
    public private(set) var turns = 0
    public var lastActivity: Date?
    private var startDay: Day?
    /// Results still owed to the tool calls of the message that ended the last turn; sent first in his next message.
    private var pending: [Owed] = []
    /// What happened by touch since the last turn (a yes, a no, an undo), told with his next words.
    private var notes: [String] = []
    private var viewHash: UInt64?
    private var work = Work()
    /// Set by the agent from `AgentConfig.reminders`. Off: no remind_minutes in what the model reads, and a
    /// remind field it sends anyway is ignored.
    var reminders = true
    /// Set by the agent from `AgentConfig.quietEnd`. On: a message whose calls are all plain captures or
    /// changes that went through, with nothing the model must read, ends the turn without a second request;
    /// the app's own summary line stands in for the say the model would have added after reading the results.
    var quietEnd = true
    /// Set by the agent from `AgentConfig.proposeHeld`. On: a message whose one acting call was held for his
    /// yes ends the turn as a proposal of that draft, without the second request in which the model would
    /// call `propose` with the draft's id.
    var proposeHeld = false
    /// Set by the agent from `AgentConfig.botName`: told once, at the start of a conversation, in the turn's
    /// own text (never in the cached system prompt).
    var botName: String?
    /// Set by the agent from `AgentConfig.saysLess` ("Ne kadar konuşsun": Az). Told like the name.
    var saysLess = false
    /// Set by the agent from `AgentConfig.memory`. Off: nothing of what the bot keeps about him is told,
    /// and `keep` and `forget` are unknown tools.
    var memory = false
    /// Set by the agent from `AgentConfig.relations`. Off: no `after` in what the model reads, and one it
    /// sends anyway is dropped.
    var relations = false
    /// What he did to the list by touch since the last turn (the page, "Unut"). Kept apart from `notes` so
    /// that nothing of it is told while memory is off.
    private var knowsNotes: [String] = []

    /// His things as the model may read them: without his reminder choices when reminders are off, and with
    /// each `after` naming the open thing it comes after (closed ones in between skipped), or none when
    /// relations are off.
    private func shown(_ s: OffloadState) -> OffloadState {
        var c = s
        if !reminders { c.things = c.things.map { var t = $0; t.remindMinutes = nil; return t } }
        if s.things.contains(where: { $0.after != nil }) {
            c.things = c.things.map { var t = $0; t.after = relations && t.state == .open ? Order.earlier(of: $0, in: s)?.id : nil; return t }
        }
        return c
    }

    /// A tool's fields as the tools offer them: a remind field the model sent although the tools offer none
    /// is dropped, not applied. So is `after` without relations; with them, an `after` that is the exact
    /// title of one open thing (a thing added earlier in the same message has no id the model could know)
    /// becomes that thing's id.
    private func asOffered(_ o: [String: JSONValue]) -> [String: JSONValue] {
        var o = o
        if !reminders {
            o["remind_minutes"] = nil
            o["remind_said"] = nil
        }
        if !relations {
            o["after"] = nil
        } else if case .string(let name)? = o["after"], work.state[ThingID(name)] == nil {
            let named = work.state.things.filter { $0.state == .open && $0.kind == .thing && Similar.tokens($0.title) == Similar.tokens(name) }
            if named.count == 1 { o["after"] = .string(named[0].id.rawValue) }
        }
        return o
    }

    struct Owed: Hashable, Sendable {
        var id: String
        var text: String
        var isError = false
    }

    /// The turn in progress.
    struct Work: Hashable, Sendable {
        var id = ""
        /// His words, kept with every thing the turn adds.
        var words = ""
        /// His things as the turn's tools have changed them so far.
        var state = OffloadState()
        var applied: [Op] = []
        /// What the `undo` tool would undo: everything the last turn applied.
        var undo: [Outcome] = []
        var undid = false
        var nextDraft = 1
        var errors: [String] = []
        var tools: [String: Int] = [:]
        var calls: [TurnBundle.ToolCall] = []
        /// What the bot keeps about him as the turn's tools have changed it so far, and those changes in order.
        var knows = Knows()
        var kept: [Knows.Change] = []
        /// What the `undo` tool would also take back: what the last turn kept, corrected or forgot.
        var knowsUndo: [Knows.Change] = []
    }

    public init(id: String) { self.id = id }

    /// A logged turn at its start: the messages as they were sent and his things as they stood.
    init(replaying b: TurnBundle) {
        id = "replay"
        messages = b.messages
        turns = 1
        work = Work(id: b.utterance, words: b.words, state: b.startState)
        work.state.appliedUtterances.append(b.utterance)
    }

    /// Every tool call of the turn with its result, for the turn bundle.
    public var toolCalls: [TurnBundle.ToolCall] { work.calls }

    /// What the turn's tools applied, dates resolved, in order.
    public var applied: [Op] { work.applied }
    public var undid: Bool { work.undid }
    public var toolErrors: [String] { work.errors }
    public var toolCounts: [String: Int] { work.tools }
    /// What the turn kept, corrected or forgot about him, in order (the Session applies it to the real list).
    public var kept: [Knows.Change] { work.kept }
    /// His things as the turn left them (the Session re-applies `applied` to the real state).
    public var workingState: OffloadState { work.state }
    /// The last turn ended with a question or a draft he has not answered yet.
    public var awaitsAnswer: Bool { !pending.isEmpty }

    /// Over: silent for ten minutes, a new day, or long (but never in the middle of a question).
    public func isStale(at date: Date, day: Day) -> Bool {
        if let s = startDay, s != day { return true }
        if lastActivity.map({ date.timeIntervalSince($0) > Self.idleSeconds }) ?? false { return true }
        return turns >= Self.maxTurns && !awaitsAnswer
    }

    // MARK: - Turns

    /// Starts a turn with his words. The first turn carries the date table; every turn carries now,
    /// and the view as he sees it when his things changed since the view the agent last read.
    public mutating func begin(_ call: Session.AssistCall, language: AppLanguage = .turkish) {
        turns += 1
        if shownDraft != nil { spokeSinceShown = true }
        work = Work(id: call.utterance, words: call.words, state: call.state, undo: call.undo)
        // The Session applies the turn under this id; the working copy carries it too, so a draft made
        // here is simulated on exactly the state the Session will hold.
        work.state.appliedUtterances.append(call.utterance)
        work.knows = call.knows
        work.knowsUndo = call.knowsUndo
        let now = call.now
        let dates = DateTables.table(for: language)
        if memory { notes += knowsNotes }
        knowsNotes = []
        var text = notes.isEmpty ? "" : "since your last turn: " + notes.joined(separator: "; ") + "\n\n"
        notes = []
        text += "now: \(dates.nowLine(now))\n\n"
        if messages.isEmpty {
            startDay = now.day
            if let botName { text += "the name he gave you: \(botName)\n\n" }
            if saysLess { text += "he asked you to say less: one short line when you speak, answering what he said first, and no remarks of your own.\n\n" }
            // Like the name: his data goes in the turn's own text, and the cached system prompt stays the app's.
            if memory { text += call.knows.block + "\n\n" }
            text += "dates:\n\(dates.dayTable(now).joined(separator: "\n"))\n\n"
        }
        let h = Self.viewHash(call.state, day: now.day)
        if h != viewHash {
            viewHash = h
            text += "view:\n\(AgentView.render(shown(call.state), now: now).joined(separator: "\n"))\n\n"
        }
        text += "<words>\n\(call.words)\n</words>"
        var content: [JSONValue] = pending.map(toolResult)
        content.append(.object(["type": .string("text"), "text": .string(text)]))
        pending = []
        messages.append(.object(["role": .string("user"), "content": .array(content)]))
    }

    /// Something that happened by touch (a yes, a no, an undo, a tap in a pop), told at his next words.
    public mutating func note(_ text: String) { notes.append(text) }

    /// What he did to the list of what the bot keeps (the page, "Unut" on the stage line), told at his next words.
    public mutating func noteKnows(_ text: String) { knowsNotes.append(text) }

    /// The draft left his screen (accepted, declined or replaced).
    public mutating func clearShown() { shownDraft = nil }

    /// The things alone decide whether the view is sent again (not the utterance ids, not the minute).
    static func viewHash(_ s: OffloadState, day: Day) -> UInt64 {
        var copy = s
        copy.appliedUtterances = [day.iso]
        return Simulator.hash(copy)
    }

    public enum Step: Hashable, Sendable {
        /// Tool results were added; send the next request.
        case again
        case done(TurnEnd)
        case failed(InterpretFailure)
    }

    /// Past the step limit: the last request may not call tools, and is asked to say where things stand.
    mutating func closeTools() {
        guard case .object(var m)? = messages.last, case .array(var content)? = m["content"] else { return }
        content.append(.object(["type": .string("text"), "text": .string(
            "(Step limit for this turn. No more tools. Tell him in a sentence or two what you did and what is still open.)")]))
        m["content"] = .array(content)
        messages[messages.count - 1] = .object(m)
    }

    /// Reads one Messages API response, runs its tool calls on the working copy and says what comes next.
    /// A turn ends with `say`, `ask` or `propose` (or plain text), and only when every other call of
    /// the same message went through; otherwise the results go back and the agent corrects itself.
    public mutating func receive(_ r: HTTPResponse, now: Now, dates: any DateResolver = TableDateResolver(.mixed), final: Bool = false) -> Step {
        guard (200..<300).contains(r.status) else { return .failed(Agent.failure(status: r.status, headers: r.headers, body: r.body)) }
        guard case .object(let root)? = JSONValue.parse(r.body), case .array(let content)? = root["content"] else {
            return .failed(.malformed("response is not a message"))
        }
        switch root["stop_reason"] {
        case .string("refusal")?: return .failed(.refusal)
        case .string("max_tokens")?: return .failed(.truncated)
        default: break
        }
        messages.append(.object(["role": .string("assistant"), "content": .array(content)]))
        let calls: [(id: String, name: String, input: JSONValue)] = final ? [] : content.compactMap { b in
            guard case .object(let o) = b, o["type"] == .string("tool_use"), case .string(let id)? = o["id"],
                  case .string(let name)? = o["name"] else { return nil }
            return (id, name, o["input"] ?? .null)
        }
        guard !calls.isEmpty else {
            // Plain text ends the turn as its final words.
            let text = content.compactMap { b -> String? in
                if case .object(let o) = b, o["type"] == .string("text"), case .string(let t)? = o["text"] { return t }
                return nil
            }.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
            if text.isEmpty { return .done(.reply(nil)) }
            guard let problem = Voice.problem(text) else { return .done(.reply(text)) }
            if final { return .done(.reply(nil)) }
            work.errors.append("voice")
            messages.append(.object(["role": .string("user"), "content": .array([.object(["type": .string("text"), "text": .string(
                "(Not shown to him: \(problem). Write it again.)")])])]))
            return .again
        }
        // Actions and reads first, in order; the turn-ending call is judged after them.
        var results: [String: Owed] = [:]
        var blocked = false
        var quiet = true
        var held: [(call: String, draft: String)] = []
        for c in calls where !Self.endingTools.contains(c.name) {
            work.tools[c.name, default: 0] += 1
            let res = execute(c.name, c.input, now: now, dates: dates)
            if let d = res.draft { held.append((c.id, d)) }
            if res.isError || res.held { blocked = true }
            if res.isError || res.held || !res.plain { quiet = false }
            results[c.id] = Owed(id: c.id, text: res.text, isError: res.isError)
        }
        var end: TurnEnd?
        var shown: String?
        // One ending call counts. A draft or a question outranks a line beside it, whatever their order
        // (a03, a08: "propose" with a "say" in the same message must end as the proposal).
        let rank = ["propose": 0, "ask": 1, "say": 2]
        let endings = calls.enumerated().filter { Self.endingTools.contains($0.element.name) }
            .sorted { (rank[$0.element.name] ?? 3, $0.offset) < (rank[$1.element.name] ?? 3, $1.offset) }.map(\.element)
        // The message's one action was held for his yes, and all the model would do next is call propose
        // with that draft: code shows the draft now. A say beside it was written as if the change had gone
        // through and is never shown; a question or a draft of the model's own is left to the model.
        if proposeHeld, !final, let h = held.first, calls.count - endings.count == 1, endings.allSatisfy({ $0.name == "say" }),
           let d = drafts[h.draft], d.effect.showsItsReasons, d.effect.rows.count <= Self.maxShownRows {
            results[h.call] = Owed(id: h.call, text: Self.shownAsDraft(results[h.call]?.text ?? ""))
            for c in endings {
                work.tools[c.name, default: 0] += 1
                results[c.id] = Owed(id: c.id, text: "not shown to him: the change needs his yes, so the draft was shown to him instead", isError: true)
            }
            end = .proposal(d, line: nil, answers: [])
            shown = d.id
        }
        for c in (end == nil ? endings : []) {
            work.tools[c.name, default: 0] += 1
            guard end == nil else {
                results[c.id] = Owed(id: c.id, text: "ignored: a turn ends with one of say, ask or propose")
                continue
            }
            let res = finish(c.name, c.input, now: now, dates: dates)
            if let e = res.end, !blocked {
                end = e
                if case .proposal(let d, _, _) = e { shown = d.id }
                results[c.id] = Owed(id: c.id, text: res.text)
            } else if res.end != nil {
                results[c.id] = Owed(id: c.id, text: "not shown to him: a call in the same message did not go through (see its result). Handle that first, then end the turn again.", isError: true)
            } else {
                results[c.id] = Owed(id: c.id, text: res.text, isError: true)
            }
        }
        let ordered = calls.compactMap { results[$0.id] }
        work.calls += calls.compactMap { c in results[c.id].map { TurnBundle.ToolCall(name: c.name, input: c.input, result: $0.text, isError: $0.isError) } }
        if let end {
            if let shown { shownDraft = shown; spokeSinceShown = false }
            pending = ordered
            return .done(end)
        }
        // A keep or a forget that went through ends quietly too: the app shows the line ("Aklımda tutuyorum: ...",
        // with "Unut") from the turn's result, so the model has nothing to add after reading its own result.
        if quietEnd, !final, quiet, calls.allSatisfy({ Self.actingTools.contains($0.name) || memory && Self.memoryTools.contains($0.name) }) {
            pending = ordered
            return .done(.reply(nil))
        }
        messages.append(.object(["role": .string("user"), "content": .array(ordered.map(toolResult))]))
        return .again
    }

    /// A change whose "do" came as the action and its fields in one string (`"not_today {\"id\":\"w1\"}"`,
    /// seen often on the small model): the fields are taken out to sit beside "do". Anything else is left as sent.
    static func unpackedChange(_ item: JSONValue) -> JSONValue {
        guard case .object(var c) = item, case .string(let packed)? = c["do"], !actingTools.contains(packed),
              let space = packed.firstIndex(of: " ") else { return item }
        let name = String(packed[..<space])
        guard actingTools.contains(name),
              case .object(let fields)? = JSONValue.parse(Data(packed[space...].trimmingCharacters(in: .whitespaces).utf8)) else { return item }
        c.merge(fields) { mine, _ in mine }
        c["do"] = .string(name)
        return .object(c)
    }

    static let endingTools: Set<String> = ["say", "ask", "propose"]
    /// The card shows this many effect rows; a draft with more is proposed by the model, whose line sums it up.
    static let maxShownRows = 5

    /// A held call's result, once code has shown its draft: the model reads it with his next words.
    static func shownAsDraft(_ result: String) -> String {
        guard case .object(var o)? = JSONValue.parse(Data(result.utf8)) else { return result }
        o["next"] = .string("shown to him as a draft, with the app's own line; nothing changes until he says yes")
        return Prompt.encodeLine(.object(o))
    }
    static let actingTools: Set<String> = ["add", "edit", "move", "close", "drop", "restore", "not_today", "close_work"]
    /// Not acting tools: they change what the bot keeps about him, never his things, and never go into a draft.
    static let memoryTools: Set<String> = ["keep", "forget"]

    private func toolResult(_ r: Owed) -> JSONValue {
        var o: [String: JSONValue] = ["type": .string("tool_result"), "tool_use_id": .string(r.id), "content": .string(r.text)]
        if r.isError { o["is_error"] = .bool(true) }
        return .object(o)
    }

    // MARK: - Tools

    struct ToolResult {
        var text: String
        var isError = false
        /// Not applied because it needs his yes: a `say` in the same message is held back.
        var held = false
        /// The draft a held call was kept as.
        var draft: String?
        /// An acting call that went through with nothing the model has to read (no date note).
        var plain = false
        var end: TurnEnd?
    }

    /// A typed error: a code, a plain reason, and close matches when an id or a title was the problem.
    private mutating func error(_ code: String, _ reason: String, matches: [Thing] = [], now: Now? = nil) -> ToolResult {
        work.errors.append(code)
        var o: [String: JSONValue] = ["error": .string(code), "reason": .string(reason)]
        if !matches.isEmpty, let now {
            o["close_matches"] = .array(matches.map { .object(["id": .string($0.id.rawValue), "title": .string($0.title), "sits": .string(AgentView.sits($0, now: now))]) })
        }
        return ToolResult(text: Prompt.encodeLine(.object(o)), isError: true)
    }

    /// Open things (and things closed today) whose titles are nearest to `text`; with no text, what is on today.
    func matches(for text: String?, now: Now) -> [Thing] {
        let state = shown(work.state)
        let pool = state.things.filter { $0.state == .open || $0.closedOn == now.day }
        guard let text, !text.isEmpty else {
            return Array((DayView.things(state, on: now.day, today: now.day) + pool).uniqued().prefix(Self.maxMatches))
        }
        let scored = pool.map { ($0, Similar.score($0.title, text)) }.filter { $0.1 > 0 }.sorted { $0.1 > $1.1 }
        return Array((scored.map(\.0) + (scored.isEmpty ? pool : [])).prefix(Self.maxMatches))
    }

    /// A tool's input as one operation, checked by the core's strict decoder.
    private mutating func decode(_ name: String, _ input: [String: JSONValue], now: Now) -> Result<Op, DecodeError> {
        var o = input
        var op = name
        if name == "close", let a = o["amount"], a != .null { op = "close_part" }
        // A null means "not said" everywhere but in edit, where it clears the field.
        if name != "edit" { for (k, v) in o where v == .null { o[k] = nil } }
        o["op"] = .string(op)
        do { return .success(try Op(json: .object(o))) } catch let e as DecodeError { return .failure(e) } catch { return .failure(.notJSON) }
    }

    static func describe(_ e: DecodeError) -> String {
        switch e {
        case .missingField(_, let f): return "\(f) is required"
        case .unknownField(let op, let f): return "\(f) is not a field of \(op)"
        case .wrongType(_, let f, let expected): return "\(f) must be \(expected)"
        case .badValue(_, let f, let reason): return "\(f): \(reason)"
        default: return String(describing: e)
        }
    }

    mutating func execute(_ name: String, _ input: JSONValue, now: Now, dates: any DateResolver) -> ToolResult {
        guard case .object(var o) = input else { return error("bad_input", "\(name): the input must be an object") }
        func string(_ k: String) -> String? { if case .string(let s)? = o[k] { return s } else { return nil } }
        switch name {
        case "view":
            guard let f = string("from").flatMap(Day.init(iso:)), let t = string("to").flatMap(Day.init(iso:)) else {
                return error("bad_input", "from and to must be dates YYYY-MM-DD")
            }
            guard f <= t, f.days(until: t) <= 61 else { return error("bad_input", "from must not be after to; at most 62 days") }
            return ToolResult(text: AgentView.days(shown(work.state), now: now, from: f, through: t).joined(separator: "\n"))
        case "thing":
            guard let raw = string("id") else { return error("bad_input", "id is required") }
            guard let t = shown(work.state)[ThingID(raw)] else { return unknown(ThingID(raw), hint: nil, now: now) }
            return ToolResult(text: AgentView.detail(t, now: now))
        case "apply":
            guard let id = string("draft_id") else { return error("bad_input", "draft_id is required") }
            guard id == shownDraft, spokeSinceShown, let d = drafts[id] else {
                return error("not_allowed", "apply is only for the draft on his screen, after he said yes to it in words")
            }
            let out = Reducer.reduce(work.state, d.ops, now: now, source: work.words, dates: dates)
            guard out.rejected.isEmpty, out.questions.isEmpty, !out.applied.isEmpty else {
                return error("stale_draft", "his things changed since that draft; make the changes again")
            }
            work.state = out.state
            work.applied += out.applied
            shownDraft = nil
            return ToolResult(text: Prompt.encodeLine(.object(["ok": .string("apply"), "changed": .array(d.effect.rows.map { .string($0.title) })])))
        case "undo":
            guard !work.undo.isEmpty || !work.knowsUndo.isEmpty else { return error("nothing_to_undo", "nothing was changed in the turn before this one") }
            guard work.applied.isEmpty, work.kept.isEmpty, !work.undid else { return error("not_allowed", "undo comes first in a turn, once") }
            work.state = work.undo.reversed().reduce(work.state) { Reducer.undo($1, in: $0) }
            for c in work.knowsUndo.reversed() { work.knows.revert(c) }
            work.undid = true
            return ToolResult(text: Prompt.encodeLine(.object(["ok": .string("undo"), "undone": .string("everything the last turn changed")])))
        case "keep" where memory:
            guard let kind = string("kind").flatMap(Knows.Fact.Kind.init(rawValue:)), let text = string("text") else {
                return error("bad_input", "keep: kind (person, routine, work or other) and text are required")
            }
            // The guard against invention, and against text that did not come from him: the same tolerant
            // matcher as for date words (decision log §71).
            let said = string("said")?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !Similar.tokens(said).isEmpty else { return error("not_his_words", "said is required: his own words this fact came from, as he said them. Nothing was kept.") }
            if let word = dates.unheard(said, in: heard).first {
                return error("not_his_words", "\"\(word)\" in said is not a word he said, and nothing was kept. Keep only what he said himself, with his own words in said.")
            }
            switch work.knows.keeping(kind, text, said: said, replaces: string("replaces"), on: now.day) {
            case .failure(let r): return refused(r)
            case .success(let change):
                work.knows.apply(change)
                work.kept.append(change)
                var o: [String: JSONValue] = ["ok": .string("keep"), "id": .string(change.fact.id), "text": .string(change.fact.text)]
                if case .corrected(_, let was) = change { o["replaced"] = .string(was.text) }
                return ToolResult(text: Prompt.encodeLine(.object(o)), plain: true)
            }
        case "forget" where memory:
            guard case .array(let items)? = o["ids"], !items.isEmpty else { return error("bad_input", "forget: ids is required, with at least one fact id") }
            let ids = items.compactMap { v -> String? in if case .string(let s) = v { return s } else { return nil } }
            guard ids.count == items.count else { return error("bad_input", "forget: ids are strings (\"k1\")") }
            switch work.knows.forgetting(ids) {
            case .failure(let r): return refused(r)
            case .success(let changes):
                for c in changes { work.knows.apply(c) }
                work.kept += changes
                return ToolResult(text: Prompt.encodeLine(.object(["ok": .string("forget"), "forgot": .array(changes.map { .string($0.fact.id) })])), plain: true)
            }
        case _ where Self.actingTools.contains(name):
            let allowSimilar = o.removeValue(forKey: "allow_similar") == .bool(true)
            switch decode(name, asOffered(o), now: now) {
            case .failure(let e): return error("bad_input", "\(name): \(Self.describe(e))")
            case .success(let op):
                if let (field, word) = unheard(op, dates: dates) {
                    return error("not_his_words", "\"\(word)\" in \(field.rawValue)_said is not a word he said, and nothing was applied. A _said field takes his own words only: use only his words, as he said them. If the reading is unclear, ask him.")
                }
                let (gated, note) = Self.withoutDatelessDates(op, words: work.words, dates: dates)
                guard let gated else {
                    return error("no_date_words", "\"\(op.said[.when] ?? "")\" in when_said holds no day or time, so nothing was moved. If he named a day, send his words for it; if he did not, leave it where it is or ask him.")
                }
                return act(gated, hint: string("title") ?? string("span"), allowSimilar: allowSimilar, now: now, dates: dates, note: note)
            }
        default:
            return error("unknown_tool", "there is no tool named \(name)")
        }
    }

    /// A fact that was not kept (or forgotten), as a typed error like the acting tools'.
    private mutating func refused(_ r: Knows.Refusal) -> ToolResult {
        work.errors.append(r.code)
        var o: [String: JSONValue] = ["error": .string(r.code), "reason": .string(r.reason)]
        if case .similar(let f) = r { o["fact"] = .object(["id": .string(f.id), "kind": .string(f.kind.rawValue), "text": .string(f.text)]) }
        return ToolResult(text: Prompt.encodeLine(.object(o)), isError: true)
    }

    /// His words in this conversation: every <words> block he sent, this turn's included (an answer to a
    /// question comes in a later turn than the words it answers).
    var heard: [String] {
        messages.flatMap { m -> [String] in
            guard case .object(let o) = m, o["role"] == .string("user"), case .array(let content)? = o["content"] else { return [] }
            return content.compactMap { b -> String? in
                guard case .object(let x) = b, case .string(let t)? = x["text"], let a = t.range(of: "<words>\n"),
                      let z = t.range(of: "\n</words>", options: .backwards), a.upperBound <= z.lowerBound else { return nil }
                return String(t[a.upperBound..<z.lowerBound])
            }
        }
    }

    /// The first said field with a word he did not say, and that word.
    func unheard(_ op: Op, dates: any DateResolver) -> (DateField, String)? {
        let his = heard
        for field in [DateField.when, .deadline, .remind] {
            if let said = op.said[field], let word = dates.unheard(said, in: his).first { return (field, word) }
        }
        return nil
    }

    /// A said field whose words hold no date or time word at all cannot carry a day, a time or a deadline
    /// (c01: the whole sentence sent as when_said with today). The op goes on without that date, and the
    /// note says so in the result; a refusal would cost a round and could become a needless question.
    /// nil: nothing is left to apply (a move has only its day).
    ///
    /// An add that sends a day or a deadline with no said words for it is held to the same rule only where
    /// code can know he named none (c01 with thinking off: "çamaşırları asmam lazım" put on today): the add's
    /// span is made of this turn's words, and this turn's words (`words`) hold no date word at all. A day
    /// that comes without said words in any other way stays: his answer to a question about an earlier
    /// thing, a span from another turn, no span.
    static func withoutDatelessDates(_ op: Op, words: String = "", dates: any DateResolver) -> (op: Op?, note: String?) {
        var empty = [DateField.when, .deadline].filter { f in op.said[f].map { !dates.holdsDateWord($0) } ?? false }
        if case .add(let n) = op.action, let span = op.span.map(Similar.tokens), !span.isEmpty {
            let his = Similar.tokens(words)
            if span.allSatisfy(his.contains), !dates.holdsDateWord(words), !his.contains(where: { w in Self.nowWords.contains { w.hasPrefix($0) } }) {
                if op.said[.when] == nil, n.when != .none { empty.append(.when) }
                if op.said[.deadline] == nil, n.deadline != nil { empty.append(.deadline) }
            }
        }
        guard !empty.isEmpty else { return (op, nil) }
        var out = op
        for f in empty { out.said[f] = nil }
        switch op.action {
        case .add(var n):
            if empty.contains(.when) {
                n.when = .none
                // A fixed entry without its time is a plain thing.
                if n.kind == .fixed { n.kind = .thing }
            }
            if empty.contains(.deadline) { n.deadline = nil }
            out.action = .add(n)
            return (out, "his words hold no day or time; it was added without one")
        case .edit(let id, var p):
            guard empty.contains(.deadline) else { return (op, nil) }
            p.deadline = .unchanged
            out.action = .edit(id, p)
            return (out, "his words hold no day or time; the deadline was left as it was")
        case .move:
            return empty.contains(.when) ? (nil, nil) : (out, nil)
        default:
            return (out, nil)
        }
    }

    /// Words for "at once" that the date tables do not hold: with one of them, today may be what he meant.
    static let nowWords = ["şimdi", "hemen", "birazdan", "now"]

    private mutating func unknown(_ id: ThingID, hint: String?, now: Now) -> ToolResult {
        error("unknown_id", "no thing has the id \(id); use an id from the view", matches: matches(for: hint, now: now), now: now)
    }

    /// One action through the core: checked, dry-run for its effect, then applied to the working copy,
    /// or held as a draft when it would change things he did not name.
    private mutating func act(_ op: Op, hint: String?, allowSimilar: Bool, now: Now, dates: any DateResolver, note: String? = nil) -> ToolResult {
        let name = op.action.name
        if let id = op.action.target, work.state[id] == nil { return unknown(id, hint: hint, now: now) }
        if let id = Self.earlier(op), work.state[id] == nil { return unknown(id, hint: id.rawValue, now: now) }
        if case .add(let n) = op.action, !allowSimilar {
            let near = work.state.things.filter { $0.state == .open && Similar.alike($0.title, n.title) }
            if !near.isEmpty {
                return error("similar_exists", "an open thing with a similar title already exists. If he means that one, use its id (move, edit, close) and add nothing. If this is truly a second thing, call add again with allow_similar true.",
                             matches: Array(near.prefix(Self.maxMatches)), now: now)
            }
        }
        let draftID = "\(work.id)-d\(work.nextDraft)"
        let d = Simulator.simulate([op], on: work.state, now: now, id: draftID, dates: dates)
        if let e = d.rejected[0] { return rejected(e, op, now: now) }
        if let q = d.questions.first { return dateUnclear(q) }
        if d.effect.needsConsent {
            work.nextDraft += 1
            drafts[draftID] = d
            var o: [String: JSONValue] = ["needs_consent": .bool(true), "not_applied": .string(name)]
            if case .object(let rows) = Self.describe(d, state: work.state) { o.merge(rows) { a, _ in a } }
            o["why"] = .string(Self.consentReason(d.effect, state: work.state))
            o["next"] = .string("nothing changed yet. propose this draft_id with one line, or do something smaller.")
            return ToolResult(text: Prompt.encodeLine(.object(o)), held: true, draft: draftID)
        }
        let before = Set(work.state.things.map(\.id))
        let out = Reducer.reduce(work.state, [op], now: now, source: work.words, dates: dates)
        guard let applied = out.applied.first else { return error("not_applied", "\(name) could not be applied") }
        work.state = out.state
        work.applied.append(applied)
        let id = op.action.target ?? out.state.things.map(\.id).first { !before.contains($0) }
        var o: [String: JSONValue] = ["ok": .string(name)]
        if let id, let t = shown(out.state)[id] {
            o["id"] = .string(id.rawValue)
            o["title"] = .string(t.title)
            o["sits"] = .string(AgentView.sits(t, now: now))
            if let a = t.after { o["after"] = .string(a.rawValue) }
        }
        if let n = [note, Self.dateNote(asked: op, applied: applied)].compactMap({ $0 }).joined(separator: "; ") as String?, !n.isEmpty {
            o["date_note"] = .string(n)
        }
        return ToolResult(text: Prompt.encodeLine(.object(o)), plain: o["date_note"] == nil)
    }

    /// The thing an add or an edit says its thing comes after.
    static func earlier(_ op: Op) -> ThingID? {
        switch op.action {
        case .add(let n): return n.after
        case .edit(_, let p): if case .set(let id) = p.after { return id } else { return nil }
        default: return nil
        }
    }

    /// His words won over the value the model sent: say so, so its line names the right day.
    static func dateNote(asked: Op, applied: Op) -> String? {
        func when(_ a: Action) -> When? {
            switch a {
            case .add(let n): return n.when
            case .move(_, let w): return w
            default: return nil
            }
        }
        func deadline(_ a: Action) -> Deadline? {
            switch a {
            case .add(let n): return n.deadline
            case .edit(_, let p): if case .set(let d) = p.deadline { return d } else { return nil }
            default: return nil
            }
        }
        var notes: [String] = []
        if let words = asked.said[.when], let a = when(asked.action), let b = when(applied.action), a != b, a != .none {
            notes.append("\"\(words)\" was read as \(AgentView.when(b))")
        }
        // The end of a spoken range sets the length: name it when it differs from the minutes sent.
        if let words = asked.said[.when], case .add(let a) = asked.action, case .add(let b) = applied.action, let m = b.minutes, a.minutes != m {
            notes.append("\"\(words)\" lasts \(m) minutes by its end, used instead of the minutes sent")
        }
        if let words = asked.said[.deadline], let a = deadline(asked.action), let b = deadline(applied.action), a != b {
            notes.append("\"\(words)\" was read as \(b.day.iso)" + (b.time.map { " \($0.hhmm)" } ?? ""))
        }
        return notes.isEmpty ? nil : notes.joined(separator: "; ")
    }

    private mutating func dateUnclear(_ q: DateQuestion) -> ToolResult {
        let readings = q.candidates.map(\.description).joined(separator: ", ")
        return error("date_unclear", q.candidates.isEmpty
            ? "\"\(q.phrase)\" was not understood as a date and nothing was applied. Hold the thing without the date and ask him when, or ask first."
            : "\"\(q.phrase)\" has more than one reading (\(readings)) and nothing was applied. Ask him which, then send his answer in the _said field.")
    }

    /// A reducer rejection as a code and a plain reason that names what can be done instead.
    private mutating func rejected(_ e: OpError, _ op: Op, now: Now) -> ToolResult {
        let code = TraceLog.code(e)
        let thing = op.action.target.flatMap { work.state[$0] }
        let title = thing.map { "\"\($0.title)\"" } ?? "it"
        let reason: String
        switch e {
        case .unknownID(let id): return unknown(id, hint: nil, now: now)
        case .notOnToday:
            if let d = thing?.deadline, d.day <= now.day {
                let fact = d.day == now.day ? "its deadline is today" : "its deadline (\(d.day.iso)) passed"
                reason = "\(title) has no day of its own: it shows on today only because \(fact). It can get a new deadline (edit deadline), lose its deadline (edit deadline null, then it waits without a day), or be dropped. If he did not say which, ask him."
            } else if let seen = thing.flatMap({ shown(work.state)[$0.id] }), Order.carrier(of: seen, in: shown(work.state)) != nil {
                reason = "\(title) has no day of its own: it shows where it does only because it was said in order with a thing that sits there. Use move to give it a day of its own."
            } else {
                reason = "\(title) is not on today's list; it sits: \(thing.map { AgentView.sits($0, now: now) } ?? "elsewhere"). Use move for a chosen day."
            }
        case .alreadyClosed(let id): reason = "\(work.state[id].map { "\"\($0.title)\"" } ?? title) is already closed; restore reopens it"
        case .afterItself: reason = "\(title) would come after itself, so the order was left as it was. Set after on the thing that comes later, naming the one before it."
        case .notClosed: reason = "\(title) is open; there is nothing to restore"
        case .notAWork: reason = "\(title) has no hours or steps; close it without an amount"
        case .isAWork: reason = "\(title) is a work the app plans over days: it takes a day only (no time, no part), a new deadline (edit), or not_today"
        case .fixedEntry: reason = "\(title) is a fixed entry: it passes by itself and is never closed or skipped. Move it to a new time, or drop it."
        case .notForFixedEntry(let what):
            switch what {
            case "weekly": reason = "only a fixed entry repeats weekly; send kind fixed with weekly and time"
            case "deadline": reason = "a fixed entry takes no deadline; without a clock time it is a plain thing"
            case "measure": reason = "a fixed entry takes no hours or steps; a thing with hours or steps is a work"
            case "order": reason = "after takes plain things only; a fixed entry has its clock time, and nothing was applied. Send it again without after."
            default:
                if let words = op.said[.when] {
                    // His words win over the time sent: a reading with a day only leaves the entry without a time.
                    reason = "\"\(words)\" holds no clock time as read, and his words win over the time sent, so nothing was applied. If he said a time, put all his words for it in when_said; if he did not, ask him the time or hold it as a plain thing."
                } else {
                    reason = "a fixed entry needs a clock time (day and time, or weekly and time); without a clock time it is a plain thing"
                }
            }
        case .noOpenShareToday: reason = "\(title) has no open share today"
        case .dayInPast(let d): reason = "\(d.iso) is in the past; use today or a later day from the date table"
        case .dayTooFar(let d): reason = "\(d.iso) is too far away"
        case .badAmount: reason = "the amount must be positive: half hours, or whole steps"
        case .workHasNoDay: reason = "a thing with hours or steps is planned by the app toward its deadline: leave out day, time and part, or leave out hours"
        case .emptyTitle: reason = "the title is empty"
        case .badSay, .duplicate: reason = "not allowed here"
        }
        return error(Self.snake(code), reason)
    }

    static func snake(_ s: String) -> String {
        s.reduce(into: "") { out, c in
            if c.isUppercase { out += "_" + c.lowercased() } else { out.append(c) }
        }.replacingOccurrences(of: "_i_d", with: "_id")
    }

    static func consentReason(_ e: Effect, state: OffloadState) -> String {
        var parts: [String] = []
        if !e.unnamed.isEmpty {
            parts.append("it also changes " + e.unnamed.compactMap { state[$0].map { "\"\($0.title)\"" } }.joined(separator: ", "))
        }
        if e.newlyUnplaced > 0 { parts.append("\(e.newlyUnplaced) hours of work would no longer fit before their deadlines") }
        if e.newOverlap { parts.append("two fixed entries would overlap") }
        for id in e.spread {
            parts.append("today's hours of " + (state[id].map { "\"\($0.title)\"" } ?? "the work") + " would be spread over other days he did not choose")
        }
        return parts.joined(separator: "; ")
    }

    // MARK: - Ending a turn

    private mutating func finish(_ name: String, _ input: JSONValue, now: Now, dates: any DateResolver) -> ToolResult {
        guard case .object(let o) = input else { return error("bad_input", "\(name): the input must be an object") }
        func string(_ k: String) -> String? { if case .string(let s)? = o[k] { return s.trimmingCharacters(in: .whitespacesAndNewlines) } else { return nil } }
        func strings(_ k: String) -> [String]? {
            guard let v = o[k], v != .null else { return [] }
            guard case .array(let a) = v else { return nil }
            let s = a.compactMap { x -> String? in if case .string(let t) = x { return t } else { return nil } }
            return s.count == a.count ? s : nil
        }
        switch name {
        case "say":
            guard let t = string("text"), !t.isEmpty else { return error("bad_input", "say: text is required") }
            if let p = Voice.problem(t) { return error("voice", "not shown to him: \(p). Write it again.") }
            return ToolResult(text: "said", end: .reply(t))
        case "ask":
            guard let q = string("question"), !q.isEmpty, let answers = strings("answers") else {
                return error("bad_input", "ask: question and answers (strings) are required")
            }
            guard (2...4).contains(answers.count) else { return error("bad_input", "ask: give 2 to 4 ready answers") }
            if let p = Voice.problem(q) ?? answers.lazy.compactMap(Voice.problem).first { return error("voice", "not shown to him: \(p). Write it again.") }
            return ToolResult(text: "asked; his answer comes with his next words", end: .ask(question: q, answers: answers))
        case "propose":
            guard let line = string("line"), !line.isEmpty, let answers = strings("answers") else {
                return error("bad_input", "propose: line is required; answers are strings")
            }
            if let p = Voice.problem(line) { return error("voice", "not shown to him: \(p). Write it again.") }
            let draft: Draft
            var shownNote = ""
            if let id = string("draft_id") {
                guard o["changes"] == nil || o["changes"] == .null else { return error("bad_input", "propose: send draft_id or changes, not both") }
                guard let d = drafts[id] else { return error("unknown_draft", "there is no draft \(id); send the changes themselves") }
                // The turn may have moved on since the draft was made: it is dry-run again where things stand now.
                let fresh = d.stateHash == Simulator.hash(work.state) ? d : Simulator.simulate(d.ops, on: work.state, now: now, id: id, dates: dates)
                guard fresh.isClean, !fresh.effect.rows.isEmpty else { return error("stale_draft", "that draft no longer fits his things; send the changes themselves") }
                draft = fresh
            } else {
                guard case .array(let items)? = o["changes"], !items.isEmpty else { return error("bad_input", "propose: send draft_id, or changes with at least one item") }
                var ops: [Op] = []
                var problems: [String] = []
                var notes: [String] = []
                for (i, item) in items.enumerated() {
                    guard case .object(var c) = Self.unpackedChange(item), case .string(let tool)? = c["do"], Self.actingTools.contains(tool) else {
                        problems.append("change \(i): \"do\" is the action's name alone (one of \(Self.actingTools.sorted().joined(separator: ", "))), with its fields beside it, like {\"do\":\"move\",\"id\":\"t1\",\"day\":\"2026-11-30\"}")
                        continue
                    }
                    c["do"] = nil
                    c["allow_similar"] = nil
                    switch decode(tool, asOffered(c), now: now) {
                    case .failure(let e): problems.append("change \(i) \(tool): \(Self.describe(e))")
                    case .success(let op):
                        if let id = op.action.target, work.state[id] == nil { problems.append("change \(i) \(tool): no thing has the id \(id)") }
                        if let id = Self.earlier(op), work.state[id] == nil { problems.append("change \(i) \(tool): after names no thing (\(id)); use an id from the view") }
                        // A draft may hold a day the bot chose itself ("hafta sonunu boşalt" → Monday): he sees it and
                        // nothing changes without his yes. So words he did not say are dropped from the said field
                        // and the value stays, where a call of its own would be refused (a03, a08: six lost requests).
                        // Only when none of the said words are his: his own words with one added ("yarın sabah 11'de"
                        // for "yarın 11'de") are still refused, or he would agree to a reading he did not say.
                        var op = op
                        for field in [DateField.when, .deadline, .remind] {
                            guard let said = op.said[field] else { continue }
                            let strangers = dates.unheard(said, in: heard)
                            guard let word = strangers.first else { continue }
                            if strangers.count == said.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).count {
                                op.said[field] = nil
                            } else {
                                problems.append("change \(i) \(tool): \"\(word)\" in \(field.rawValue)_said is not a word he said; use only his words, and if the reading is unclear, ask him")
                            }
                        }
                        // The same gate as a call of its own: a draft cannot stamp a day his words do not hold.
                        let (gated, note) = Self.withoutDatelessDates(op, words: work.words, dates: dates)
                        if gated == nil {
                            problems.append("change \(i) \(tool): \"\(op.said[.when] ?? "")\" in when_said holds no day or time, so it moves nothing; send his words for the day, or leave the change out")
                        }
                        if let note { notes.append("change \(i) \(tool): \(note)") }
                        ops.append(gated ?? op)
                    }
                }
                guard problems.isEmpty else { return error("bad_input", problems.joined(separator: "; ")) }
                let id = "\(work.id)-d\(work.nextDraft)"
                let d = Simulator.simulate(ops, on: work.state, now: now, id: id, dates: dates)
                for (k, e) in d.rejected.sorted(by: { $0.key < $1.key }) {
                    var r = rejected(e, ops[k], now: now).text
                    if case .object(let ro)? = JSONValue.parse(Data(r.utf8)), case .string(let reason)? = ro["reason"] { r = reason }
                    problems.append("change \(k): \(r)")
                }
                for q in d.questions { problems.append("date \"\(q.phrase)\": " + (q.candidates.isEmpty ? "not understood" : "readings \(q.candidates.map(\.description).joined(separator: ", "))") + "; ask him") }
                guard problems.isEmpty else { return error("not_applicable", problems.joined(separator: "; ")) }
                guard !d.effect.rows.isEmpty else { return error("no_change", "these changes would change nothing") }
                work.nextDraft += 1
                draft = d
                if !notes.isEmpty { shownNote = ". The draft differs from what you sent: " + notes.joined(separator: "; ") }
            }
            drafts[draft.id] = draft
            return ToolResult(text: "shown to him; nothing changes until he says yes" + shownNote, end: .proposal(draft, line: line, answers: Array(answers.prefix(4))))
        default:
            return error("unknown_tool", "there is no tool named \(name)")
        }
    }

    /// A draft's effect in the agent's terms: one row per thing that changes, and the days whose load changes.
    static func describe(_ d: Draft, state: OffloadState) -> JSONValue {
        let rows: [JSONValue] = d.effect.rows.map { r in
            var o: [String: JSONValue] = ["id": .string(r.id.rawValue), "title": .string(r.title)]
            switch r.change {
            case .added: o["change"] = .string("added")
            case .closed: o["change"] = .string("closed")
            case .dropped: o["change"] = .string("dropped")
            case .reopened: o["change"] = .string("reopened")
            case .edited: o["change"] = .string("edited")
            case .when(let a, let b): o["change"] = .string("moved"); o["from"] = .string(AgentView.when(a)); o["to"] = .string(AgentView.when(b))
            case .deadline(let a, let b): o["change"] = .string("deadline"); o["from"] = .string(a?.day.iso ?? "none"); o["to"] = .string(b?.day.iso ?? "none")
            case .shares(let a, let b):
                o["change"] = .string("shares")
                o["to"] = .object(Dictionary(uniqueKeysWithValues: b.map { ($0.key.iso, JSONValue.number($0.value)) }))
                o["from"] = .object(Dictionary(uniqueKeysWithValues: a.map { ($0.key.iso, JSONValue.number($0.value)) }))
            }
            return .object(o)
        }
        return .object(["draft_id": .string(d.id), "changes": .array(rows)])
    }
}

private extension Array where Element == Thing {
    /// The first of each id, order kept.
    func uniqued() -> [Thing] {
        var seen: Set<ThingID> = []
        return filter { seen.insert($0.id).inserted }
    }
}

/// Titles that may name the same thing ("Duş", "Duş al"). A soft check: the agent decides.
public enum Similar {
    /// Lower case with Turkish i, split on anything that is not a letter or a digit.
    static func tokens(_ s: String) -> [String] {
        s.replacingOccurrences(of: "I", with: "ı").replacingOccurrences(of: "İ", with: "i").lowercased()
            .split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }

    /// The same word, or one a stem of the other ("rapor", "raporu").
    static func same(_ a: String, _ b: String) -> Bool {
        if a == b { return true }
        let (short, long) = a.count <= b.count ? (a, b) : (b, a)
        return short.count >= 3 && long.hasPrefix(short)
    }

    /// The share of the shorter title's words found in the longer one (0 to 1).
    public static func score(_ a: String, _ b: String) -> Double {
        let x = tokens(a), y = tokens(b)
        let (short, long) = x.count <= y.count ? (x, y) : (y, x)
        guard !short.isEmpty else { return 0 }
        return Double(short.filter { s in long.contains { same(s, $0) } }.count) / Double(short.count)
    }

    public static func alike(_ a: String, _ b: String) -> Bool { score(a, b) == 1 }
}

/// The hard limits of the agent's own words, checked by code. A line that breaks one goes back to
/// the agent with the reason and is written again; it is never swapped for a template. Length of
/// sentences and warmth belong to the prompt and the evals, not here.
public enum Voice {
    /// Whole words (with their endings) that never appear.
    static let forbiddenStems = ["gecikmiş", "kaçırdın", "odaklan", "aferin", "tebrik", "mükemmel"]
    static let forbiddenWords = ["hadi", "görev", "görevin", "görevler", "görevlerin", "görevi", "harika", "süper", "bravo", "helal"]
    static let forbiddenPhrases = ["geride kal", "yetişmen lazım", "iyi gidiyorsun", "güzel bir iş", "güzel iş", "iyi iş", "eline sağlık", "great job", "good job", "nice work", "nice job", "well done", "you're behind", "overdue", "hurry"]
    /// Room for four unhurried sentences; past this the stage cannot hold it.
    public static let maxCharacters = 600

    /// nil when the text may be shown; otherwise what to change, in plain words.
    public static func problem(_ text: String) -> String? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty { return "it is empty" }
        if t.contains("!") { return "no exclamation marks" }
        if t.unicodeScalars.contains(where: { $0.properties.isEmojiPresentation }) { return "no emoji" }
        if t.count > maxCharacters { return "too long (\(t.count) characters; keep it to a few short sentences)" }
        if t.filter({ $0 == "?" }).count > 1 { return "one question at most" }
        let lower = t.replacingOccurrences(of: "I", with: "ı").replacingOccurrences(of: "İ", with: "i").lowercased()
        let words = Similar.tokens(t)
        if let w = forbiddenWords.first(where: words.contains) ?? forbiddenStems.first(where: { s in words.contains { $0.hasPrefix(s) } })
            ?? forbiddenPhrases.first(where: lower.contains) {
            return "the wording \"\(w)\" is not used (no praise, no lateness or guilt, no orders)"
        }
        return nil
    }

    public static func isCalm(_ text: String) -> Bool { problem(text) == nil }
}
