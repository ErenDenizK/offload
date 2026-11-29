import Foundation
import OffloadCore

/// Replays a case file through the real Interpreter (and the assistant loop) with canned answers or
/// a real transport, and scores the result. Run: `swift run Evals` (see README).
public enum EvalRunner {
    public struct Case: Hashable, Sendable {
        public var id: String
        public var words: String
        public var now: Now
        public var start: OffloadState
        /// "place" or "assistant".
        public var route: String
        /// The reference answer for a placed case: its facts are the expected facts.
        public var reference: JSONValue?
        /// For an assistant case: "proposal", "reply" or "ask".
        public var assistantEnd: String?
        /// Canned answers: the fast path's JSON text, and the assistant's turns (content blocks).
        public var cannedFast: JSONValue?
        public var cannedAssistant: [[JSONValue]]
    }

    public struct CaseScore: Hashable, Codable, Sendable {
        public var id: String
        public var pass: Bool
        public var routeOK: Bool
        public var gotRoute: String
        public var datesMatched: Int
        public var datesTotal: Int
        public var end: String?
        public var missing: [String]
        public var extra: [String]
        public var latencyMs: Int
        public var usage: Usage
        public var error: String?
    }

    public struct Scorecard: Hashable, Codable, Sendable {
        public var promptVersions: [String]
        public var mode: String
        public var cases: [CaseScore]
        public var passed: Int { cases.filter(\.pass).count }
        public var routeAccuracy: Double { cases.isEmpty ? 0 : Double(cases.filter(\.routeOK).count) / Double(cases.count) }
        public var dateAccuracy: Double {
            let t = cases.reduce(0) { $0 + $1.datesTotal }
            return t == 0 ? 1 : Double(cases.reduce(0) { $0 + $1.datesMatched }) / Double(t)
        }

        /// The printed scorecard.
        public var text: String {
            var lines = ["Offload evals · \(mode) · prompts \(promptVersions.joined(separator: ", "))", ""]
            for c in cases {
                let mark = c.pass ? "pass" : "FAIL"
                var line = "\(mark)  \(c.id.padding(toLength: 5, withPad: " ", startingAt: 0)) route \(c.gotRoute)\(c.routeOK ? "" : " (wrong)")"
                if c.datesTotal > 0 { line += "  dates \(c.datesMatched)/\(c.datesTotal)" }
                if let e = c.end { line += "  end \(e)" }
                line += "  \(c.latencyMs) ms  in \(c.usage.input) out \(c.usage.output) cached \(c.usage.cacheRead)"
                if let e = c.error { line += "  error \(e)" }
                lines.append(line)
                for m in c.missing { lines.append("        missing: \(m)") }
                for x in c.extra { lines.append("        extra:   \(x)") }
            }
            let tokens = cases.reduce(Usage()) { Usage(input: $0.input + $1.usage.input, output: $0.output + $1.usage.output,
                                                       cacheWrite: $0.cacheWrite + $1.usage.cacheWrite, cacheRead: $0.cacheRead + $1.usage.cacheRead) }
            let latencies = cases.map(\.latencyMs).sorted()
            lines += ["", "passed \(passed)/\(cases.count) · route \(percent(routeAccuracy)) · dates \(percent(dateAccuracy))"
                        + " · latency p50 \(TraceReport.percentile(latencies, 0.5)) ms p95 \(TraceReport.percentile(latencies, 0.95)) ms",
                      "tokens in \(tokens.input) out \(tokens.output) cached \(tokens.cacheRead) · cost about $"
                        + String(format: "%.4f", Pricing.haiku.cost(tokens)) + " (estimate, Haiku 5.5 prices)"]
            return lines.joined(separator: "\n") + "\n"
        }

        func percent(_ x: Double) -> String { String(format: "%.0f%%", x * 100) }
    }

    // MARK: - Loading

    /// One JSON object per line (see `Evals/cases.jsonl`).
    public static func load(_ text: String) -> [Case] {
        text.split(separator: "\n").compactMap { line in
            guard case .object(let o)? = JSONValue.parse(Data(line.utf8)), case .string(let id)? = o["id"],
                  case .string(let words)? = o["words"], case .string(let nowText)? = o["now"] else { return nil }
            let parts = nowText.split(separator: " ")
            guard parts.count == 2, let d = Day(iso: String(parts[0])), let t = ClockTime(hhmm: String(parts[1])) else { return nil }
            let now = Now(day: d, time: t)
            var assistant: [[JSONValue]] = []
            if case .object(let c)? = o["canned"], case .array(let turns)? = c["assistant"] {
                for case .array(let blocks) in turns { assistant.append(blocks) }
            }
            var cannedFast: JSONValue?
            if case .object(let c)? = o["canned"] { cannedFast = c["fast"] }
            return Case(id: id, words: words, now: now, start: state(o["existing"], now: now),
                        route: { if case .string(let r)? = o["route"] { return r } else { return "place" } }(),
                        reference: o["reference"], assistantEnd: { if case .string(let e)? = o["assistant_end"] { return e } else { return nil } }(),
                        cannedFast: cannedFast, cannedAssistant: assistant)
        }
    }

    /// The starting things of a case, by explicit fields (fake content only).
    static func state(_ v: JSONValue?, now: Now) -> OffloadState {
        guard case .array(let items)? = v else { return OffloadState() }
        let things = items.compactMap { item -> Thing? in
            guard case .object(let o) = item, case .string(let id)? = o["id"], case .string(let title)? = o["title"] else { return nil }
            func s(_ k: String) -> String? { if case .string(let x)? = o[k] { return x } else { return nil } }
            var t = Thing(id: ThingID(id), title: title)
            if s("kind") == "fixed" { t.kind = .fixed }
            let time = s("time").flatMap(ClockTime.init(hhmm:))
            if let w = s("weekly").flatMap(Weekday.init(rawValue:)), let time { t.when = .weekly(w, time) }
            else if let d = s("day").flatMap(Day.init(iso:)) { t.when = time.map { .time(d, $0) } ?? .day(d, part: nil) }
            else if s("day") == "today" { t.when = time.map { .time(now.day, $0) } ?? .day(now.day, part: nil) }
            if let d = s("deadline").flatMap(Day.init(iso:)) { t.deadline = Deadline(day: d) }
            if case .number(let h)? = o["hours"] { t.work = Work(unit: .hours, total: h) }
            if case .number(let m)? = o["minutes"] { t.minutes = Int(m) }
            return t
        }
        return Reducer.settle(OffloadState(things: things), now: now)
    }

    // MARK: - Running

    /// `key` nil runs on the canned answers; a key runs on `live` (a real transport). The key is
    /// passed through to the request header only; it is never printed or stored.
    public static func run(_ cases: [Case], key: String? = nil, live: (any Transport)? = nil, config: InterpreterConfig = .init(),
                           clock: @escaping @Sendable () -> TimeInterval = { 0 }) async -> Scorecard {
        var scores: [CaseScore] = []
        for c in cases {
            let transport: any Transport = (key != nil ? live : nil) ?? CannedTransport(fast: c.cannedFast, assistant: c.cannedAssistant)
            scores.append(await score(c, transport: transport, key: key ?? "canned", config: config, clock: clock))
        }
        return Scorecard(promptVersions: [PromptVersions.fast, PromptVersions.assistant], mode: key == nil ? "canned" : "live", cases: scores)
    }

    static func score(_ c: Case, transport: any Transport, key: String, config: InterpreterConfig,
                      clock: @escaping @Sendable () -> TimeInterval) async -> CaseScore {
        let t0 = clock()
        let r = await Interpreter(transport: transport, config: config).interpret(c.words, state: c.start, now: c.now, key: key)
        var usage = r.usage ?? Usage()
        var score = CaseScore(id: c.id, pass: false, routeOK: false, gotRoute: "-", datesMatched: 0, datesTotal: 0, end: nil,
                              missing: [], extra: [], latencyMs: 0, usage: usage, error: nil)
        guard case .success(let u) = r.outcome else {
            if case .failure(let f) = r.outcome { score.error = TraceLog.code(f) }
            score.latencyMs = Int((clock() - t0) * 1000)
            return score
        }
        score.gotRoute = u.route.rawValue
        score.routeOK = u.route.rawValue == c.route
        if u.route == .place {
            let got = facts(Reducer.reduce(c.start, u.ops, now: c.now), before: c.start, today: c.now.day)
            var expected: [String] = []
            if let ref = c.reference, let b = try? OpDecoder.decode(Interpreter.normalized(Interpreter.encode(ref))) {
                expected = facts(Reducer.reduce(c.start, b.ops, now: c.now), before: c.start, today: c.now.day)
            }
            score.missing = expected.filter { !got.contains($0) }
            score.extra = got.filter { !expected.contains($0) }
            let dated = expected.filter(hasDate)
            score.datesTotal = dated.count
            score.datesMatched = dated.filter(got.contains).count
            score.pass = score.routeOK && score.missing.isEmpty && score.extra.isEmpty
        } else {
            let a = await Assistant(transport: transport, config: config).turn(Conversation(id: "eval-\(c.id)"), words: c.words,
                                                                                state: c.start, now: c.now, key: key)
            for x in a.usage {
                usage.input += x.input; usage.output += x.output; usage.cacheRead += x.cacheRead; usage.cacheWrite += x.cacheWrite
            }
            score.usage = usage
            switch a.outcome {
            case .success(.proposal): score.end = "proposal"
            case .success(.reply): score.end = "reply"
            case .success(.ask): score.end = "ask"
            case .success(.apply): score.end = "apply"
            case .success(.undo): score.end = "undo"
            case .failure(let f): score.error = TraceLog.code(f)
            }
            score.pass = score.routeOK && score.error == nil && (c.assistantEnd == nil || score.end == c.assistantEnd)
        }
        score.latencyMs = Int((clock() - t0) * 1000)
        return score
    }

    static func hasDate(_ fact: String) -> Bool {
        fact.range(of: #"\d{4}-\d{2}-\d{2}|\d{2}:\d{2}"#, options: .regularExpression) != nil
    }

    /// The scored facts of an outcome: one plain line per thing added or changed, plus questions.
    public static func facts(_ out: Outcome, before: OffloadState, today: Day) -> [String] {
        func when(_ w: When) -> String {
            switch w {
            case .none: return "undated"
            case .day(let d, let p): return "day \(d.iso)" + (p.map { " \($0.rawValue)" } ?? "")
            case .time(let d, let t): return "at \(d.iso) \(t.hhmm)"
            case .weekly(let w, let t): return "every \(w.rawValue) \(t.hhmm)"
            }
        }
        let old = Set(before.things.map(\.id))
        var f = out.state.things.compactMap { t -> String? in
            if !old.contains(t.id) {
                var s = "add \(t.kind.rawValue) \(when(t.when))"
                if let d = t.deadline { s += " due \(d.day.iso)" + (d.time.map { " \($0.hhmm)" } ?? "") }
                if let w = t.work { s += " \(w.unit.rawValue) \(Int(w.total))" }
                return s
            }
            guard let o = before[t.id], o != t else { return nil }
            if o.state != t.state { return "\(t.id) \(t.state.rawValue)" }
            if o.when != t.when { return "\(t.id) \(when(t.when))" }
            if o.deadline != t.deadline { return "\(t.id) due \(t.deadline?.day.iso ?? "none")" }
            if let s = t.work?.share(on: today), o.work?.share(on: today) != s { return "\(t.id) today \(s.status.rawValue) \(s.done)" }
            return nil
        }
        if case .unclear(_, let choices)? = out.unclear { f.append("unclear \(choices.count)") }
        for q in out.questions { f.append("question \(q.field.rawValue) \(q.candidates.count)") }
        return f
    }
}

/// Canned Messages API answers for evals and previews: the fast answer first, then the assistant's turns.
public actor CannedTransport: Transport {
    private var replies: [HTTPResponse]

    public init(fast: JSONValue?, assistant: [[JSONValue]]) {
        var r: [HTTPResponse] = []
        if let fast { r.append(Self.message(String(data: Interpreter.encode(fast), encoding: .utf8) ?? "{}")) }
        r += assistant.map { Self.turn($0) }
        replies = r
    }

    public func send(_ request: HTTPRequest) async throws(TransportError) -> HTTPResponse {
        guard !replies.isEmpty else { throw .other("no canned reply") }
        return replies.removeFirst()
    }

    static let usage: JSONValue = .object(["input_tokens": .number(1500), "output_tokens": .number(200),
                                           "cache_creation_input_tokens": .number(0), "cache_read_input_tokens": .number(1500)])

    public static func message(_ text: String) -> HTTPResponse {
        HTTPResponse(status: 200, body: Interpreter.encode(.object([
            "type": .string("message"), "role": .string("assistant"), "stop_reason": .string("end_turn"), "usage": usage,
            "content": .array([.object(["type": .string("text"), "text": .string(text)])]),
        ])))
    }

    public static func turn(_ blocks: [JSONValue]) -> HTTPResponse {
        HTTPResponse(status: 200, body: Interpreter.encode(.object([
            "type": .string("message"), "role": .string("assistant"), "stop_reason": .string("tool_use"), "usage": usage,
            "content": .array(blocks),
        ])))
    }
}
