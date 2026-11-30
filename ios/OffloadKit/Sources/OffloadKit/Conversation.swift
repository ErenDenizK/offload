import Foundation
import OffloadCore

/// How an assistant turn ends. Only `apply` and `undo` change anything, and the Session does that.
public enum TurnEnd: Hashable, Sendable {
    case proposal(Draft, line: String?, answers: [String])
    case ask(question: String, answers: [String])
    /// nil when the model's text broke the voice rules: the app shows its own template line.
    case reply(String?)
    case apply(Draft)
    case undo
}

/// The assistant's conversation as pure data: the append-only messages, the drafts code minted,
/// the ids the model was shown, and the gates. No clock, no I/O: `Assistant` drives it with a transport.
public struct Conversation: Hashable, Sendable {
    public static let maxRequests = 5
    public static let maxSimulations = 3
    public static let maxTurns = 12
    public static let idleSeconds: TimeInterval = 600

    public private(set) var messages: [JSONValue] = []
    /// Ids that appeared in a view sent to the model. Anything else is refused before the reducer.
    public private(set) var knownIDs: Set<ThingID> = []
    public private(set) var drafts: [String: Draft] = [:]
    /// The draft on his screen, and whether he has spoken since it was shown.
    public private(set) var shownDraft: String?
    public private(set) var userTurnSinceShown = false
    public private(set) var lastApplied: String?
    public private(set) var userTurnSinceApplied = false
    public private(set) var turns = 0
    public private(set) var requests = 0
    public private(set) var simulations = 0
    public var lastActivity: Date?
    /// Results still owed to the turn-ending tool calls; sent first in his next message.
    private var pending: [(id: String, text: String)] = []
    private var endingID: String?
    private var nextDraft = 1
    private var viewHash: UInt64?
    /// A prefix for draft ids, unique per conversation, so drafts are distinct utterances.
    public let id: String

    public init(id: String) { self.id = id }

    public static func == (a: Conversation, b: Conversation) -> Bool {
        a.messages == b.messages && a.drafts == b.drafts && a.shownDraft == b.shownDraft && a.turns == b.turns && a.id == b.id
            && a.pending.map(\.id) == b.pending.map(\.id) && a.pending.map(\.text) == b.pending.map(\.text)
    }

    public func hash(into h: inout Hasher) {
        h.combine(id)
        h.combine(turns)
        h.combine(messages.count)
    }

    /// The conversation is over: too long, or silent for ten minutes.
    public func isStale(at date: Date) -> Bool {
        turns >= Self.maxTurns || lastActivity.map { date.timeIntervalSince($0) > Self.idleSeconds } ?? false
    }

    // MARK: - Turns

    /// Starts a turn with his words. The first turn carries now, the date table and the view; later
    /// turns carry a fresh view only if his things changed.
    public mutating func begin(words: String, state: OffloadState, now: Now, language: AppLanguage = .turkish) {
        requests = 0
        simulations = 0
        turns += 1
        if shownDraft != nil { userTurnSinceShown = true }
        if lastApplied != nil { userTurnSinceApplied = true }
        let h = Simulator.hash(state)
        var text = ""
        if messages.isEmpty || h != viewHash {
            let view = AssistantView.render(state, now: now)
            knownIDs.formUnion(view.ids)
            viewHash = h
            if messages.isEmpty {
                let dates = DateTables.table(for: language)
                text = "now: \(dates.nowLine(now))\n\ndates:\n\(dates.dayTable(now).joined(separator: "\n"))\n\nview:\n\(view.lines.joined(separator: "\n"))\n\n"
            } else {
                text = "view now:\n\(view.lines.joined(separator: "\n"))\n\n"
            }
        }
        text += "<words>\n\(words)\n</words>"
        var content: [JSONValue] = pending.map { toolResult($0.id, $0.text, isError: false) }
        content.append(.object(["type": .string("text"), "text": .string(text)]))
        pending = []
        messages.append(.object(["role": .string("user"), "content": .array(content)]))
    }

    /// What happened to the turn-ending tool call, told to the model at his next words.
    public mutating func note(_ text: String) {
        pending = pending.map { $0.id == endingID ? ($0.id, text) : $0 }
    }

    public mutating func markApplied(_ draftID: String) {
        lastApplied = draftID
        userTurnSinceApplied = false
        shownDraft = nil
    }

    public mutating func clearShown() { shownDraft = nil }

    public enum Step: Hashable, Sendable {
        /// Tool results were added; send the next request.
        case again
        case done(TurnEnd)
        case failed(InterpretFailure)
    }

    /// Reads one Messages API response, runs its tool calls and says what comes next.
    public mutating func receive(_ r: HTTPResponse, state: OffloadState, now: Now) -> Step {
        guard (200..<300).contains(r.status) else { return .failed(Interpreter.failure(status: r.status, headers: r.headers, body: r.body)) }
        guard case .object(let root)? = JSONValue.parse(r.body), case .array(let content)? = root["content"] else {
            return .failed(.malformed("response is not a message"))
        }
        switch root["stop_reason"] {
        case .string("refusal")?: return .failed(.refusal)
        case .string("max_tokens")?: return .failed(.truncated)
        default: break
        }
        messages.append(.object(["role": .string("assistant"), "content": .array(content)]))
        let calls: [(String, String, JSONValue)] = content.compactMap { b in
            guard case .object(let o) = b, o["type"] == .string("tool_use"), case .string(let id)? = o["id"],
                  case .string(let name)? = o["name"] else { return nil }
            return (id, name, o["input"] ?? .null)
        }
        guard !calls.isEmpty else {
            // Plain text ends the turn as a reply.
            let text = content.compactMap { b -> String? in
                if case .object(let o) = b, o["type"] == .string("text"), case .string(let t)? = o["text"] { return t }
                return nil
            }.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
            return .done(.reply(Voice.isCalm(text) ? text : nil))
        }
        var results: [JSONValue] = []
        var end: TurnEnd?
        for (id, name, input) in calls {
            let r = execute(name, input, state: state, now: now)
            if let e = r.end, end == nil {
                end = e
                endingID = id
                pending.append((id, "shown"))
            } else {
                results.append(toolResult(id, r.text, isError: r.isError))
            }
        }
        if let end {
            // Results of other calls in the same message wait with the ending one.
            for case .object(let o) in results {
                if case .string(let id)? = o["tool_use_id"], case .string(let t)? = o["content"] { pending.insert((id, t), at: 0) }
            }
            return .done(end)
        }
        messages.append(.object(["role": .string("user"), "content": .array(results)]))
        return .again
    }

    mutating func countRequest() { requests += 1 }

    private func toolResult(_ id: String, _ text: String, isError: Bool) -> JSONValue {
        var o: [String: JSONValue] = ["type": .string("tool_result"), "tool_use_id": .string(id), "content": .string(text)]
        if isError { o["is_error"] = .bool(true) }
        return .object(o)
    }

    // MARK: - Tools

    struct ToolResult {
        var text: String
        var isError = false
        var end: TurnEnd?
    }

    private func error(_ s: String) -> ToolResult { ToolResult(text: s, isError: true) }

    private var idsHint: String {
        let ids = knownIDs.sorted().prefix(30).map(\.rawValue)
        return ids.isEmpty ? "no ids in view" : "ids in view: " + ids.joined(separator: ", ")
    }

    mutating func execute(_ name: String, _ input: JSONValue, state: OffloadState, now: Now) -> ToolResult {
        guard case .object(let o) = input else { return error("\(name): input must be an object") }
        func string(_ k: String) -> String? { if case .string(let s)? = o[k] { return s } else { return nil } }
        func strings(_ k: String) -> [String]? {
            guard case .array(let a)? = o[k] else { return nil }
            let s = a.compactMap { v -> String? in if case .string(let x) = v { return x } else { return nil } }
            return s.count == a.count ? s : nil
        }
        switch name {
        case "view":
            guard let f = string("from").flatMap(Day.init(iso:)), let t = string("to").flatMap(Day.init(iso:)) else {
                return error("view: from and to must be dates YYYY-MM-DD")
            }
            guard f <= t, f.days(until: t) <= 61 else { return error("view: from must be before to, at most 62 days") }
            let v = AssistantView.render(state, now: now, from: f, through: t)
            knownIDs.formUnion(v.ids)
            return ToolResult(text: v.lines.joined(separator: "\n"))
        case "thing":
            guard let raw = string("id") else { return error("thing: id must be a string") }
            let id = ThingID(raw)
            guard knownIDs.contains(id), let t = state[id] else { return error("thing \(raw): unknownID; \(idsHint)") }
            return ToolResult(text: AssistantView.detail(t, now: now))
        case "simulate":
            return simulate(o["ops"], state: state, now: now)
        case "propose":
            guard let id = string("draft_id"), let line = string("line"), let answers = strings("answers") else {
                return error("propose: draft_id, line and answers (strings) are required")
            }
            guard let d = drafts[id] else { return error("propose \(id): no such draft; simulate first") }
            guard d.stateHash == Simulator.hash(state) else { return error("propose \(id): his things changed; simulate again") }
            shownDraft = id
            userTurnSinceShown = false
            return ToolResult(text: "shown", end: .proposal(d, line: Voice.isCalm(line) ? line : nil, answers: Array(answers.prefix(4))))
        case "ask":
            guard let q = string("question"), let answers = strings("answers") else { return error("ask: question and answers are required") }
            guard (2...4).contains(answers.count) else { return error("ask: give 2 to 4 answers") }
            guard Voice.isCalm(q), q.filter({ $0 == "?" }).count <= 1 else {
                return error("ask: one question, no exclamation marks, at most four short sentences")
            }
            return ToolResult(text: "asked", end: .ask(question: q, answers: answers))
        case "reply":
            guard let t = string("text") else { return error("reply: text is required") }
            return ToolResult(text: "said", end: .reply(Voice.isCalm(t) ? t : nil))
        case "apply":
            guard let id = string("draft_id") else { return error("apply: draft_id is required") }
            guard id == shownDraft, userTurnSinceShown, let d = drafts[id] else {
                return error("apply \(id) refused: only the draft on his screen, after he answered it")
            }
            guard d.stateHash == Simulator.hash(state) else { return error("apply \(id) refused: his things changed; simulate and propose again") }
            return ToolResult(text: "applied", end: .apply(d))
        case "undo":
            guard lastApplied != nil, userTurnSinceApplied else { return error("undo refused: nothing applied in this conversation since his last words") }
            return ToolResult(text: "undone", end: .undo)
        default:
            return error("unknown tool \(name)")
        }
    }

    private mutating func simulate(_ ops: JSONValue?, state: OffloadState, now: Now) -> ToolResult {
        simulations += 1
        guard simulations <= Self.maxSimulations else { return error("simulate: at most \(Self.maxSimulations) per turn; propose a draft or ask him") }
        guard case .array(let items)? = ops else { return error("simulate: ops must be an array of operations") }
        guard !items.isEmpty else { return error("simulate: ops is empty") }
        let data = Interpreter.normalized(Interpreter.encode(.object(["ops": .array(items)])))
        let batch: DecodedBatch
        do { batch = try OpDecoder.decode(data) } catch { return self.error("simulate: \(error)") }
        var lines = batch.rejected.sorted { $0.key < $1.key }.map { "op \($0.key): \($0.value)" }
        // Positions of decoded ops within the batch, to name them in errors.
        let positions = (0..<items.count).filter { batch.rejected[$0] == nil }
        for (k, op) in batch.ops.enumerated() {
            let n = positions[k]
            switch op.action {
            case .say, .unclear: lines.append("op \(n) \(op.action.name): not allowed here; use reply or ask")
            default:
                if let id = op.action.target, !knownIDs.contains(id) || state[id] == nil {
                    lines.append("op \(n) \(op.action.name) \(id): unknownID; \(idsHint)")
                }
            }
        }
        guard lines.isEmpty else { return error(lines.joined(separator: "\n")) }
        let id = "\(self.id)-d\(nextDraft)"
        let d = Simulator.simulate(batch.ops, on: state, now: now, id: id)
        for (k, e) in d.rejected.sorted(by: { $0.key < $1.key }) {
            let op = batch.ops[k]
            let name = String(String(describing: e).prefix { $0 != "(" })  // the case; the id is named already
            lines.append("op \(positions[k]) \(op.action.name)\(op.action.target.map { " \($0)" } ?? ""): \(name)\(hint(e))")
        }
        for q in d.questions {
            let readings = q.candidates.map(\.description).joined(separator: ", ")
            lines.append("date \"\(q.phrase)\": " + (q.candidates.isEmpty ? "not understood; ask him" : "readings \(readings); ask him"))
        }
        guard lines.isEmpty else { return error(lines.joined(separator: "\n")) }
        nextDraft += 1
        drafts[id] = d
        return ToolResult(text: Prompt.encodeLine(Self.describe(d)))
    }

    private func hint(_ e: OpError) -> String {
        switch e {
        case .isAWork: return "; use not_today or edit deadline"
        case .fixedEntry: return "; fixed entries pass, they are not closed or moved to today"
        case .dayInPast: return "; copy a day from the table"
        case .noOpenShareToday: return "; the work has no open share today"
        default: return ""
        }
    }

    static func describe(_ d: Draft) -> JSONValue {
        func when(_ w: When) -> String {
            switch w {
            case .none: return "none"
            case .day(let d, let p): return d.iso + (p.map { " " + $0.rawValue } ?? "")
            case .time(let d, let t): return "\(d.iso) \(t.hhmm)"
            case .weekly(let w, let t): return "every \(w.rawValue) \(t.hhmm)"
            }
        }
        let rows: [JSONValue] = d.effect.rows.map { r in
            var o: [String: JSONValue] = ["id": .string(r.id.rawValue), "title": .string(r.title)]
            switch r.change {
            case .added: o["change"] = .string("added")
            case .closed: o["change"] = .string("closed")
            case .dropped: o["change"] = .string("dropped")
            case .reopened: o["change"] = .string("reopened")
            case .edited: o["change"] = .string("edited")
            case .when(let a, let b): o["change"] = .string("moved"); o["from"] = .string(when(a)); o["to"] = .string(when(b))
            case .deadline(let a, let b): o["change"] = .string("deadline"); o["from"] = .string(a?.day.iso ?? "none"); o["to"] = .string(b?.day.iso ?? "none")
            case .shares(let a, let b):
                o["change"] = .string("shares")
                o["to"] = .object(Dictionary(uniqueKeysWithValues: b.map { ($0.key.iso, JSONValue.number($0.value)) }))
                o["from"] = .object(Dictionary(uniqueKeysWithValues: a.map { ($0.key.iso, JSONValue.number($0.value)) }))
            }
            return .object(o)
        }
        return .object([
            "draft_id": .string(d.id),
            "changes": .array(rows),
            "days": .array(d.effect.days.map { .object(["day": .string($0.day.iso), "hours_before": .number($0.before), "hours_after": .number($0.after)]) }),
            "unplaced_hours": .number(d.effect.newlyUnplaced),
            "overlap": .bool(d.effect.newOverlap),
        ])
    }
}

/// The voice rules for the assistant's own words (assistant.md §1), checked by code.
public enum Voice {
    static let forbidden = ["geride kal", "gecikmiş", "kaçırdın", "yetişmen lazım", "hadi", "odaklan", "görev",
                            "iyi gidiyorsun", "great job", "well done", "you're behind", "overdue", "hurry"]

    /// The assistant talks with him (decision log §51): up to four short sentences. The tone limits
    /// (no praise, no guilt, no orders, no exclamation marks, one question) stay as they were.
    public static let maxSentences = 4, maxCharacters = 360

    public static func isCalm(_ text: String) -> Bool {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (try? Reducer.checkSay(t, maxSentences: maxSentences, maxCharacters: maxCharacters)) != nil else { return false }
        let lower = t.lowercased()
        if forbidden.contains(where: lower.contains) { return false }
        if t.unicodeScalars.contains(where: { $0.properties.isEmojiPresentation }) { return false }
        return t.filter { $0 == "?" }.count <= 1
    }
}
