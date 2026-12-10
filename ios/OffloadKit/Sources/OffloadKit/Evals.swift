import Foundation
import OffloadCore

/// Evals that grade the end state. A case is starting things (fake data), one or more steps in order
/// (his words, or a tap), and what must be true afterwards: things present or absent with their day,
/// part, time, deadline, kind and area, counts, and how each turn behaved (asked, proposed, replied,
/// changed nothing). A case may also turn the bot's memory on and say which facts are kept at the end, or turn
/// relations on and say which thing each thing comes after. Each case runs through the real `Session` and `Agent`; offline the model's
/// answers come from the case's script, with `--live` from the API. Run: `swift run Evals` (README).
public enum EvalRunner {
    public enum Step: Hashable, Sendable {
        /// His words, with what is expected of the turn: `end` is "reply", "ask" or "proposal", or several
        /// joined by "|" when either is right ("proposal|ask"); `changes` says whether his things may differ after it.
        case say(String, end: String?, changes: Bool?)
        /// "yes", "no" (on a draft), "undo", or "answer:<text>" (a ready answer).
        case tap(String)
    }

    /// One expected thing: found by its title, then checked field by field.
    public struct ThingExpect: Hashable, Sendable {
        /// Any of these, as a part of the title (case and Turkish i folded).
        public var match: [String]
        /// Exactly this many (default: at least one). 0 means none.
        public var count: Int?
        /// "open" (default), "done" or "dropped".
        public var state: String = "open"
        /// "today", "tomorrow", a date, or "none" for no day.
        public var day: String?
        public var part: String?
        public var time: String?
        /// A date, or "none".
        public var deadline: String?
        public var kind: String?
        public var area: String?
        /// His reminder choice (`remind_minutes`): minutes, 0 at its hour, -1 never.
        public var remind: Int?
        /// A part of the title of the open thing it comes after (`Order.earlier`), or "none".
        public var after: String?
    }

    /// One expected fact among what the bot keeps about him: found by its text.
    public struct FactExpect: Hashable, Sendable {
        /// Any of these, as a part of the text (case and Turkish i folded).
        public var match: [String]
        /// Exactly this many (default: at least one). 0 means none.
        public var count: Int?
        public var kind: String?
    }

    public struct Expect: Hashable, Sendable {
        public var things: [ThingExpect] = []
        /// What the bot keeps about him at the end (`"knows"`), fact by fact.
        public var knows: [FactExpect] = []
        /// Facts at the end, minus facts at the start (`"kept"`).
        public var kept: Int?
        /// The facts are exactly as at the start (`"knows_unchanged"`).
        public var knowsUnchanged = false
        /// Parts the bot's lines of the run must hold, and must not (`"says"`, `"says_not"`; case folded).
        public var says: [String] = []
        public var saysNot: [String] = []
        /// Open things at the end, minus open things at the start.
        public var added: Int?
        /// His things are exactly as at the start.
        public var unchanged = false
        /// Operations whose effect on the start state is the expected change (title-free facts).
        public var reference: [Op]?
        /// Other changes that are equally right (`"or"` beside `"ops"`): the case passes if any one matches.
        public var orReference: [[Op]] = []
    }

    public struct Case: Hashable, Sendable {
        public var id: String
        public var note: String?
        public var now: Now
        public var start: OffloadState
        public var steps: [Step]
        /// The model's answers for an offline run, one list of content blocks per request, in order. nil: live only.
        public var script: [[JSONValue]]?
        public var expect: Expect
        /// Runs with `AgentConfig.reminders` on (`"reminders": true` in the case file), whatever the run's config.
        public var reminders = false
        /// Runs with `AgentConfig.memory` on (`"memory": true`), with these facts kept at the start (`"knows"`:
        /// objects with id, kind and text; fake content only).
        public var memory = false
        public var knows = Knows()
        /// Runs with `AgentConfig.relations` on (`"relations": true`). A starting thing may name the thing it
        /// comes after (`"after"`: an id).
        public var relations = false
    }

    public struct CaseScore: Hashable, Codable, Sendable {
        public var id: String
        /// Passed every run.
        public var pass: Bool
        public var passes: Int
        public var runs: Int
        /// What did not hold, from the first run that failed.
        public var failures: [String]
        /// One entry per turn of the last run.
        public var latenciesMs: [Int]
        public var rounds: [Int]
        public var usage: Usage
        public var skipped: Bool
        /// The model's tool calls, visible text and the tool results it got, for each run that failed (live only).
        public var transcripts: [[String]]? = nil
        /// Thinking blocks seen in the responses, over all runs.
        public var thinkingBlocks: Int? = nil
        /// Tool calls with a `_said` field and a span, over all runs: [said words inside the span, not inside].
        public var saidInSpan: [Int]? = nil
        /// The calls whose said words are not inside their span, as "said | span" (live only).
        public var saidOutside: [String]? = nil
        /// Streamed requests only, over all runs: ms from sending to the first event, to the turn's first
        /// tool name (requests that brought it), and to the end of the request.
        public var firstEventMs: [Int]? = nil
        public var firstToolMs: [Int]? = nil
        public var requestMs: [Int]? = nil
        /// Streamed runs only, one value per run: the run's first request, the one a cold cache slows. Ms to
        /// its first event, and the tokens it read from the cache (0: it found the cache cold).
        public var firstRequestEventMs: [Int]? = nil
        public var firstRequestCacheRead: [Int]? = nil
        /// Not run: the run had reached its spend cap.
        public var pastCap: Bool? = nil
    }

    /// The cache warm-ups of a run with `AgentConfig.warmCache` (one `Agent.warm` before each run of a case).
    public struct WarmReport: Hashable, Codable, Sendable {
        public var sent = 0
        public var failed = 0
        /// Not sent: the prefix had been sent less than `Agent.warmInterval` before.
        public var skipped = 0
        public var usage = Usage()
        public var costUSD = 0.0
    }

    /// Percentiles of one timing, over every streamed request that had it.
    public struct Timing: Hashable, Codable, Sendable {
        public var p50Ms: Int
        public var p95Ms: Int
        public var count: Int

        init?(_ values: [Int]) {
            guard !values.isEmpty else { return nil }
            let s = values.sorted()
            p50Ms = TraceReport.percentile(s, 0.5)
            p95Ms = TraceReport.percentile(s, 0.95)
            count = s.count
        }
    }

    public struct Scorecard: Hashable, Codable, Sendable {
        public var promptVersion: String
        public var mode: String
        public var model: String
        public var effort: String
        public var runs: Int
        public var cases: [CaseScore]
        public var passed: Int
        public var total: Int
        public var passRate: Double
        public var latencyP50Ms: Int
        public var latencyP95Ms: Int
        public var tokens: Usage
        public var costUSD: Double
        public var roundsPerTurn: Double
        /// Streamed runs only (nil otherwise).
        public var firstEvent: Timing?
        public var firstTool: Timing?
        public var request: Timing?
        /// Streamed runs only: the first request of every run, and how many of them found the cache cold.
        public var firstRequestEvent: Timing?
        public var firstRequestsCold: Int?
        /// Only with `AgentConfig.warmCache`. Its cost is not part of `costUSD`.
        public var warm: WarmReport?
        /// The run stopped before every case ran: the cost had reached this cap.
        public var stoppedAtCapUSD: Double?

        init(mode: String, config: AgentConfig, runs: Int, cases: [CaseScore], stoppedAtCapUSD: Double? = nil, warm: WarmReport? = nil) {
            self.stoppedAtCapUSD = stoppedAtCapUSD
            self.warm = warm
            promptVersion = PromptVersions.agent(reminders: config.reminders, memory: config.memory, relations: config.relations)
            self.mode = mode
            model = config.models.agent.id
            effort = config.models.agent.effort + (config.models.agent.thinking ? "" : " no-thinking")
            self.runs = runs
            self.cases = cases
            let ran = cases.filter { !$0.skipped }
            passed = ran.filter(\.pass).count
            total = ran.count
            passRate = total == 0 ? 0 : Double(passed) / Double(total)
            let latencies = ran.flatMap(\.latenciesMs).sorted()
            latencyP50Ms = TraceReport.percentile(latencies, 0.5)
            latencyP95Ms = TraceReport.percentile(latencies, 0.95)
            tokens = ran.reduce(Usage()) { Usage(input: $0.input + $1.usage.input, output: $0.output + $1.usage.output,
                                                 cacheWrite: $0.cacheWrite + $1.usage.cacheWrite, cacheRead: $0.cacheRead + $1.usage.cacheRead) }
            costUSD = config.models.agent.pricing.cost(tokens)
            let rounds = ran.flatMap(\.rounds)
            roundsPerTurn = rounds.isEmpty ? 0 : Double(rounds.reduce(0, +)) / Double(rounds.count)
            firstEvent = Timing(ran.flatMap { $0.firstEventMs ?? [] })
            firstTool = Timing(ran.flatMap { $0.firstToolMs ?? [] })
            request = Timing(ran.flatMap { $0.requestMs ?? [] })
            firstRequestEvent = Timing(ran.flatMap { $0.firstRequestEventMs ?? [] })
            if firstRequestEvent != nil { firstRequestsCold = ran.flatMap { $0.firstRequestCacheRead ?? [] }.filter { $0 == 0 }.count }
        }

        /// The printed scorecard.
        public var text: String {
            var lines = ["Offload evals · \(mode) · \(model) effort \(effort) · prompt \(promptVersion)" + (runs > 1 ? " · \(runs) runs each" : ""), ""]
            for c in cases {
                if c.skipped { lines.append("skip  \(c.id)  " + (c.pastCap == true ? "(not run: spend cap)" : "(no script; live only)")); continue }
                var line = "\(c.pass ? "pass" : "FAIL")  \(c.id.padding(toLength: 5, withPad: " ", startingAt: 0))"
                if c.runs > 1 { line += " \(c.passes)/\(c.runs)" }
                line += "  rounds \(c.rounds.map(String.init).joined(separator: "+"))  \(c.latenciesMs.reduce(0, +)) ms  in \(c.usage.input) out \(c.usage.output) cached \(c.usage.cacheRead)"
                lines.append(line)
                for f in c.failures { lines.append("        \(f)") }
            }
            lines += ["", "passed \(passed)/\(total) (\(String(format: "%.0f%%", passRate * 100))) · turn latency p50 \(latencyP50Ms) ms p95 \(latencyP95Ms) ms"
                        + " · rounds per turn \(String(format: "%.2f", roundsPerTurn))",
                      "tokens in \(tokens.input) out \(tokens.output) cached \(tokens.cacheRead) · cost about $" + String(format: "%.4f", costUSD) + " (\(model) prices)"]
            if let e = firstEvent {
                func t(_ x: Timing?) -> String { x.map { "p50 \($0.p50Ms) p95 \($0.p95Ms) ms (\($0.count))" } ?? "none" }
                lines.append("streamed: first event \(t(e)) · first tool name \(t(firstTool)) · request total \(t(request))")
                if let f = firstRequestEvent { lines.append("first request of each run: first event \(t(f)) · found the cache cold \(firstRequestsCold ?? 0) of \(f.count)") }
            }
            if let w = warm {
                lines.append("warm-ups: sent \(w.sent) failed \(w.failed) skipped \(w.skipped) · cache written \(w.usage.cacheWrite) read \(w.usage.cacheRead) tokens"
                             + " · cost about $" + String(format: "%.4f", w.costUSD) + " (not in the cost above)")
            }
            if let cap = stoppedAtCapUSD { lines.append("stopped at the spend cap of $" + String(format: "%.2f", cap) + ": the cases marked skip did not run") }
            return lines.joined(separator: "\n") + "\n"
        }
    }

    // MARK: - Loading

    /// One JSON object per line (see `Evals/cases.jsonl`).
    public static func load(_ text: String) -> [Case] {
        text.split(separator: "\n").compactMap { line in
            guard case .object(let o)? = JSONValue.parse(Data(line.utf8)), case .string(let id)? = o["id"], case .string(let nowText)? = o["now"],
                  case .array(let stepItems)? = o["steps"] else { return nil }
            let parts = nowText.split(separator: " ")
            guard parts.count == 2, let d = Day(iso: String(parts[0])), let t = ClockTime(hhmm: String(parts[1])) else { return nil }
            let now = Now(day: d, time: t)
            func s(_ o: [String: JSONValue], _ k: String) -> String? { if case .string(let x)? = o[k] { return x } else { return nil } }
            let steps: [Step] = stepItems.compactMap { item in
                guard case .object(let so) = item else { return nil }
                if let tap = s(so, "tap") { return .tap(tap) }
                guard let words = s(so, "say") else { return nil }
                var changes: Bool?
                if case .bool(let b)? = so["changes"] { changes = b }
                return .say(words, end: s(so, "end"), changes: changes)
            }
            var script: [[JSONValue]]?
            if case .array(let turns)? = o["script"] { script = turns.compactMap { if case .array(let b) = $0 { return b } else { return nil } } }
            var expect = Expect()
            if case .object(let e)? = o["expect"] {
                if case .array(let items)? = e["things"] {
                    expect.things = items.compactMap { item in
                        guard case .object(let to) = item else { return nil }
                        var match: [String] = []
                        if let m = s(to, "match") { match = [m] }
                        if case .array(let ms)? = to["match"] { match = ms.compactMap { if case .string(let x) = $0 { return x } else { return nil } } }
                        var x = ThingExpect(match: match)
                        if case .number(let n)? = to["count"] { x.count = Int(n) }
                        x.state = s(to, "state") ?? "open"
                        x.day = s(to, "day"); x.part = s(to, "part"); x.time = s(to, "time")
                        x.deadline = s(to, "deadline"); x.kind = s(to, "kind"); x.area = s(to, "area")
                        if case .number(let n)? = to["remind_minutes"] { x.remind = Int(n) }
                        x.after = s(to, "after")
                        return x
                    }
                }
                if case .array(let items)? = e["knows"] {
                    expect.knows = items.compactMap { item in
                        guard case .object(let fo) = item else { return nil }
                        var match: [String] = []
                        if let m = s(fo, "match") { match = [m] }
                        if case .array(let ms)? = fo["match"] { match = ms.compactMap { if case .string(let x) = $0 { return x } else { return nil } } }
                        var x = FactExpect(match: match, kind: s(fo, "kind"))
                        if case .number(let n)? = fo["count"] { x.count = Int(n) }
                        return x
                    }
                }
                if case .number(let n)? = e["kept"] { expect.kept = Int(n) }
                if e["knows_unchanged"] == .bool(true) { expect.knowsUnchanged = true }
                func strings(_ k: String) -> [String] {
                    guard case .array(let a)? = e[k] else { return [] }
                    return a.compactMap { if case .string(let x) = $0 { return x } else { return nil } }
                }
                expect.says = strings("says"); expect.saysNot = strings("says_not")
                if case .number(let n)? = e["added"] { expect.added = Int(n) }
                if e["unchanged"] == .bool(true) { expect.unchanged = true }
                if case .object(let r)? = e["reference"], case .array(let items)? = r["ops"] { expect.reference = items.compactMap { try? Op(json: $0) } }
                if case .object(let r)? = e["reference"], case .array(let alts)? = r["or"] {
                    expect.orReference = alts.compactMap { if case .array(let items) = $0 { return items.compactMap { try? Op(json: $0) } } else { return nil } }
                }
            }
            var facts: [Knows.Fact] = []
            if case .array(let items)? = o["knows"] {
                facts = items.compactMap { item in
                    guard case .object(let fo) = item, let id = s(fo, "id"), let kind = s(fo, "kind").flatMap(Knows.Fact.Kind.init(rawValue:)),
                          let text = s(fo, "text") else { return nil }
                    return Knows.Fact(id: id, kind: kind, text: text, kept: now.day)
                }
            }
            return Case(id: id, note: s(o, "note"), now: now, start: state(o["things"], now: now), steps: steps, script: script, expect: expect,
                        reminders: o["reminders"] == .bool(true), memory: o["memory"] == .bool(true), knows: Knows(facts: facts),
                        relations: o["relations"] == .bool(true))
        }
    }

    /// `--only n04,a04`: the named cases, in the file's order (nil: all), so unstable ones can be re-run cheaply.
    public static func select(_ cases: [Case], only: String?) -> [Case] {
        guard let only else { return cases }
        let ids = Set(only.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) })
        return cases.filter { ids.contains($0.id) }
    }

    /// The starting things of a case, by explicit fields (fake content only).
    static func state(_ v: JSONValue?, now: Now) -> OffloadState {
        guard case .array(let items)? = v else { return OffloadState() }
        func rel(_ s: String?) -> Day? {
            guard let s else { return nil }
            switch s {
            case "today": return now.day
            case "tomorrow": return now.day.adding(days: 1)
            case "yesterday": return now.day.adding(days: -1)
            default:
                if s.hasPrefix("today"), let n = Int(s.dropFirst(5)) { return now.day.adding(days: n) }  // "today-3", "today+2"
                return Day(iso: s)
            }
        }
        let things = items.compactMap { item -> Thing? in
            guard case .object(let o) = item, case .string(let id)? = o["id"], case .string(let title)? = o["title"] else { return nil }
            func s(_ k: String) -> String? { if case .string(let x)? = o[k] { return x } else { return nil } }
            var t = Thing(id: ThingID(id), title: title)
            if s("kind") == "fixed" { t.kind = .fixed }
            if let a = s("area").flatMap(Area.init(rawValue:)) { t.area = a }
            let time = s("time").flatMap(ClockTime.init(hhmm:))
            if let w = s("weekly").flatMap(Weekday.init(rawValue:)), let time { t.when = .weekly(w, time) }
            else if let d = rel(s("day")) {
                if let time { t.when = .time(d, time) }
                else if let p = s("part").flatMap(PartOfDay.init(rawValue:)) { t.when = .day(d, part: p) }
                else { t.pickedFor = d }
            }
            if let d = rel(s("deadline")) { t.deadline = Deadline(day: d) }
            if case .number(let h)? = o["hours"] { t.work = Work(unit: .hours, total: h) }
            if case .number(let m)? = o["minutes"] { t.minutes = Int(m) }
            t.after = s("after").map { ThingID($0) }
            return t
        }
        return Reducer.settle(OffloadState(things: things, nextNumber: 1), now: now)
    }

    // MARK: - Running

    /// `key` nil runs each case on its script (cases without one are skipped); a key runs on `live`.
    /// A case passes only if it passes every one of `runs` runs. The key goes to the request header only.
    /// `maxCostUSD`: no run starts once the cost so far has reached it (so the bill passes it by one run at most).
    public static func run(_ cases: [Case], key: String? = nil, live: (any Transport)? = nil, config: AgentConfig = .init(), runs: Int = 1,
                           clock: @escaping @Sendable () -> TimeInterval = { 0 }, maxCostUSD: Double? = nil, keepTranscripts: Bool = false,
                           coldGap: TimeInterval = 0, warmth: CacheWarmth = CacheWarmth()) async -> Scorecard {
        var scores: [CaseScore] = []
        var capped = false
        // With `config.warmCache`, live: one `Agent.warm` before each run, as the app sends one when the mic opens.
        var warm = WarmReport()
        func spent(_ current: Usage) -> Double {
            let all = scores.reduce(current) { Usage(input: $0.input + $1.usage.input, output: $0.output + $1.usage.output,
                                                     cacheWrite: $0.cacheWrite + $1.usage.cacheWrite, cacheRead: $0.cacheRead + $1.usage.cacheRead) }
            return config.models.agent.pricing.cost(all) + warm.costUSD
        }
        for c in cases {
            var score = CaseScore(id: c.id, pass: false, passes: 0, runs: 0, failures: [], latenciesMs: [], rounds: [], usage: Usage(), skipped: false)
            if key == nil || live == nil, c.script == nil { score.skipped = true; scores.append(score); continue }
            for _ in 0..<max(1, runs) {
                if let cap = maxCostUSD, spent(score.usage) >= cap { capped = true; break }
                let base: any Transport = (key != nil ? live : nil) ?? ScriptedTransport(c.script ?? [])
                if let key, let live {
                    // The pause that lets the five-minute cache run out, so the run's first request is the one
                    // after a real pause; the warm-up then comes where the app's would, just before his words.
                    if coldGap > 0 { try? await Task.sleep(nanoseconds: UInt64(coldGap * 1_000_000_000)) }
                    if config.warmCache {
                        var caseConfig = config
                        if c.reminders { caseConfig.reminders = true }
                        if c.memory { caseConfig.memory = true }
                        if c.relations { caseConfig.relations = true }
                        var warmer = Agent(transport: live, config: caseConfig)
                        warmer.warmth = warmth
                        switch await warmer.warm(key: key) {
                        case .sent(let u):
                            warm.sent += 1
                            warm.usage.input += u.input; warm.usage.output += u.output; warm.usage.cacheWrite += u.cacheWrite; warm.usage.cacheRead += u.cacheRead
                            warm.costUSD = config.models.agent.pricing.cost(warm.usage)
                        case .failed: warm.failed += 1
                        case .skipped: warm.skipped += 1
                        }
                    }
                }
                let r = await once(c, transport: Metered(base, clock: clock), key: key ?? "scripted", config: config, clock: clock, warmth: warmth)
                score.runs += 1
                if r.failures.isEmpty { score.passes += 1 } else if score.failures.isEmpty { score.failures = r.failures }
                // Failed live runs keep their transcript; with `keepTranscripts` every live run does (to read the bot's lines).
                if !r.failures.isEmpty || keepTranscripts, key != nil { score.transcripts = (score.transcripts ?? []) + [r.failures.map { "fail: " + $0 } + r.transcript] }
                score.thinkingBlocks = (score.thinkingBlocks ?? 0) + r.thinkingBlocks
                let sis = score.saidInSpan ?? [0, 0]
                score.saidInSpan = [sis[0] + r.saidInSpan.0, sis[1] + r.saidOutside.count]
                if key != nil, !r.saidOutside.isEmpty { score.saidOutside = (score.saidOutside ?? []) + r.saidOutside }
                score.latenciesMs = r.latencies
                score.rounds = r.rounds
                score.usage.input += r.usage.input; score.usage.output += r.usage.output
                score.usage.cacheRead += r.usage.cacheRead; score.usage.cacheWrite += r.usage.cacheWrite
                if !r.requests.isEmpty {
                    score.firstEventMs = (score.firstEventMs ?? []) + r.requests.compactMap(\.firstEventMs)
                    score.firstToolMs = (score.firstToolMs ?? []) + r.requests.compactMap(\.firstToolMs)
                    score.requestMs = (score.requestMs ?? []) + r.requests.map(\.latencyMs)
                    if let first = r.requests.first, let ms = first.firstEventMs {
                        score.firstRequestEventMs = (score.firstRequestEventMs ?? []) + [ms]
                        var read = 0
                        if let body = first.responseBody, case .object(let root)? = JSONValue.parse(Data(body.utf8)), let u = Usage.from(root["usage"]) { read = u.cacheRead }
                        score.firstRequestCacheRead = (score.firstRequestCacheRead ?? []) + [read]
                    }
                }
            }
            if score.runs == 0 { score.skipped = true; score.pastCap = true }
            score.pass = score.runs > 0 && score.passes == score.runs
            scores.append(score)
        }
        return Scorecard(mode: key == nil ? "scripted" : "live", config: config, runs: max(1, runs), cases: scores, stoppedAtCapUSD: capped ? maxCostUSD : nil,
                         warm: config.warmCache && key != nil ? warm : nil)
    }

    struct RunResult {
        var failures: [String] = []
        var latencies: [Int] = []
        var rounds: [Int] = []
        var usage = Usage()
        var end = OffloadState()
        var transcript: [String] = []
        var thinkingBlocks = 0
        var saidInSpan = (0, 0)
        var saidOutside: [String] = []
        /// The streamed requests that got at least one event, with their timings.
        var requests: [DeveloperLogEntry] = []
    }

    private final class Entries: @unchecked Sendable {
        private let lock = NSLock()
        private var items: [DeveloperLogEntry] = []
        func add(_ e: DeveloperLogEntry) { lock.withLock { items.append(e) } }
        var all: [DeveloperLogEntry] { lock.withLock { items } }
    }

    /// One run of one case through a real Session and Agent.
    static func once(_ c: Case, transport: Metered, key: String, config base: AgentConfig, clock: @escaping @Sendable () -> TimeInterval,
                     warmth: CacheWarmth = CacheWarmth()) async -> RunResult {
        var r = RunResult()
        var config = base
        if c.reminders { config.reminders = true }
        if c.memory { config.memory = true }
        if c.relations { config.relations = true }
        var session = Session(Snapshot(state: c.start, knows: c.knows == Knows() ? nil : c.knows))
        session.promptVersion = PromptVersions.agent(reminders: config.reminders, memory: config.memory, relations: config.relations)
        session.pricing = config.models.agent.pricing
        var agent = Agent(transport: transport, config: config)
        agent.clock = clock
        agent.warmth = warmth
        let entries = Entries()
        agent.developerLog = { if $0.firstEventMs != nil { entries.add($0) } }
        var date = Calendar.offload.date(c.now.day, c.now.time) ?? Date(timeIntervalSince1970: 0)

        func drive(_ event: Session.Event) async {
            var queue = session.handle(event, at: date)
            while !queue.isEmpty {
                switch queue.removeFirst() {
                case .assist(let call):
                    let result = await agent.turn(call, key: key)
                    date = date.addingTimeInterval(3)
                    queue += session.handle(.assisted(token: call.token, result), at: date)
                case .settle(let token, _): queue += session.handle(.settled(token: token), at: date)
                default: break
                }
            }
        }

        var said: [String] = []
        for (i, step) in c.steps.enumerated() {
            date = date.addingTimeInterval(5)
            switch step {
            case .tap(let what):
                switch what {
                case "yes": await drive(.accept)
                case "no": await drive(.decline)
                case "undo": await drive(.undo)
                default: if what.hasPrefix("answer:") { await drive(.answer(String(what.dropFirst(7)))) }
                }
            case .say(let words, let end, let changes):
                let before = session.state.things
                let seen = await transport.count
                let t0 = clock()
                await drive(.startListening(voice: false))
                await drive(.finish(words))
                r.latencies.append(Int((clock() - t0) * 1000))
                r.rounds.append(await transport.count - seen)
                let got: String
                switch session.phase {
                case .assistant(let t): got = t.answers.isEmpty ? "reply" : "ask"
                case .proposal: got = "proposal"
                case .held(_, let f), .notPlaced(_, let f): got = "failure:" + TraceLog.code(f)
                case .unclear: got = "unclear"
                default: got = "reply"
                }
                if let l = session.log.last, !l.fromUser, let t = l.text { said.append(t) }
                if got.hasPrefix("failure") || got == "unclear" { r.failures.append("turn \(i + 1): \(got)") }
                else if let end, !end.split(separator: "|").contains(Substring(got)) { r.failures.append("turn \(i + 1): expected \(end), got \(got)") }
                if let changes, changes != (session.state.things != before) {
                    r.failures.append("turn \(i + 1): expected \(changes ? "a change" : "no change"), got \(changes ? "none" : "a change")")
                }
            }
        }
        r.usage = await transport.usage
        r.transcript = await transport.transcript
        r.thinkingBlocks = await transport.thinkingBlocks
        r.saidInSpan = (await transport.saidInside, 0)
        r.saidOutside = await transport.saidOutside
        r.end = session.state
        r.requests = entries.all
        r.failures += check(c.expect, start: c.start, end: session.state, now: c.now)
        r.failures += check(c.expect, start: c.knows, end: session.knows, said: said)
        return r
    }

    // MARK: - Grading the end state

    static func fold(_ s: String) -> String {
        s.replacingOccurrences(of: "I", with: "ı").replacingOccurrences(of: "İ", with: "i").lowercased()
    }

    /// What does not hold of the end state, in plain lines (empty: the case passes).
    public static func check(_ e: Expect, start: OffloadState, end: OffloadState, now: Now) -> [String] {
        var out: [String] = []
        func day(_ s: String) -> Day? {
            switch s {
            case "today": return now.day
            case "tomorrow": return now.day.adding(days: 1)
            default: return Day(iso: s)
            }
        }
        for x in e.things {
            let name = x.match.joined(separator: "|")
            let found = end.things.filter { t in t.state.rawValue == x.state && x.match.contains { fold(t.title).contains(fold($0)) } }
            if let n = x.count {
                if found.count != n { out.append("\"\(name)\" (\(x.state)): expected \(n), found \(found.count)" + (found.isEmpty ? "" : " (\(found.map(\.title).joined(separator: ", ")))")) }
                if n == 0 { continue }
            } else if found.isEmpty {
                out.append("\"\(name)\" (\(x.state)): not found among \(end.things.filter { $0.state.rawValue == x.state }.map(\.title))")
                continue
            }
            func problems(_ t: Thing) -> [String] {
                var p: [String] = []
                let sch = t.schedule
                if let d = x.day {
                    if d == "none" { if sch != .none { p.append("day \(AgentView.when(sch)), expected none") } }
                    else if sch.day != day(d) { p.append("day \(sch.day?.iso ?? "none"), expected \(day(d)?.iso ?? d)") }
                }
                if let part = x.part {
                    if case .day(_, let got) = sch, got?.rawValue == part {} else { p.append("part is not \(part) (\(AgentView.when(sch)))") }
                }
                if let time = x.time {
                    var got: String?
                    switch sch {
                    case .time(_, let t), .weekly(_, let t): got = t.hhmm
                    default: break
                    }
                    if got != time { p.append("time \(got ?? "none"), expected \(time)") }
                }
                if let d = x.deadline {
                    if d == "none" { if t.deadline != nil { p.append("deadline \(t.deadline!.day.iso), expected none") } }
                    else if t.deadline?.day != day(d) { p.append("deadline \(t.deadline?.day.iso ?? "none"), expected \(day(d)?.iso ?? d)") }
                }
                if let k = x.kind, t.kind.rawValue != k { p.append("kind \(t.kind.rawValue), expected \(k)") }
                if let a = x.area, t.area.rawValue != a { p.append("area \(t.area.rawValue), expected \(a)") }
                if let m = x.remind, t.remindMinutes != m { p.append("remind_minutes \(t.remindMinutes.map(String.init) ?? "default"), expected \(m)") }
                if let a = x.after {
                    let got = Order.earlier(of: t, in: end)?.title
                    if a == "none" ? got != nil : !(got.map { fold($0).contains(fold(a)) } ?? false) { p.append("comes after \(got ?? "nothing"), expected \(a)") }
                }
                return p
            }
            let all = found.map(problems)
            if !all.contains(where: \.isEmpty), let first = all.first { out.append("\"\(name)\": " + first.joined(separator: "; ")) }
        }
        let open = { (s: OffloadState) in s.things.filter { $0.state == .open }.count }
        if let n = e.added, open(end) - open(start) != n { out.append("expected \(n) more open things, got \(open(end) - open(start))") }
        if e.unchanged, end.things != start.things { out.append("expected no change; changed: " + facts(from: start, to: end, today: now.day).joined(separator: ", ")) }
        if let ops = e.reference {
            let got = facts(from: start, to: end, today: now.day)
            func differences(_ ops: [Op]) -> [String] {
                var rest = got, d: [String] = []
                for w in facts(from: start, to: Reducer.reduce(start, ops, now: now).state, today: now.day) {
                    if let i = rest.firstIndex(of: w) { rest.remove(at: i) } else { d.append("missing: \(w)") }
                }
                return d + rest.map { "extra: \($0)" }
            }
            // Measured against the first reference; an equally right alternative that matches clears it.
            let first = differences(ops)
            if !first.isEmpty, !e.orReference.contains(where: { differences($0).isEmpty }) { out += first }
        }
        return out
    }

    /// What does not hold of what the bot keeps about him at the end, and of what it said (empty: passes).
    public static func check(_ e: Expect, start: Knows, end: Knows, said: [String]) -> [String] {
        var out: [String] = []
        for x in e.knows {
            let name = x.match.joined(separator: "|")
            let found = end.facts.filter { f in x.match.contains { fold(f.text).contains(fold($0)) } }
            if let n = x.count {
                if found.count != n { out.append("fact \"\(name)\": expected \(n), found \(found.count)" + (found.isEmpty ? "" : " (\(found.map(\.text).joined(separator: " | ")))")) }
            } else if found.isEmpty {
                out.append("fact \"\(name)\": not found among \(end.facts.map(\.text))")
            }
            if let k = x.kind, !found.isEmpty, !found.contains(where: { $0.kind.rawValue == k }) { out.append("fact \"\(name)\": kind \(found[0].kind.rawValue), expected \(k)") }
        }
        if let n = e.kept, end.facts.count - start.facts.count != n { out.append("expected \(n) more facts kept, got \(end.facts.count - start.facts.count): \(end.facts.map(\.text))") }
        if e.knowsUnchanged, end.facts != start.facts { out.append("expected what he let it keep to stay as it was; now: \(end.facts.map(\.text))") }
        let all = fold(said.joined(separator: "\n"))
        for p in e.says where !all.contains(fold(p)) { out.append("the bot's lines do not hold \"\(p)\"") }
        for p in e.saysNot where all.contains(fold(p)) { out.append("the bot's lines hold \"\(p)\"") }
        return out
    }

    /// The change between two states as title-free lines: one per thing added or changed.
    public static func facts(from before: OffloadState, to after: OffloadState, today: Day) -> [String] {
        func when(_ w: When) -> String {
            switch w {
            case .none: return "undated"
            case .day(let d, let p): return "day \(d.iso)" + (p.map { " \($0.rawValue)" } ?? "")
            case .time(let d, let t): return "at \(d.iso) \(t.hhmm)"
            case .weekly(let w, let t): return "every \(w.rawValue) \(t.hhmm)"
            }
        }
        let old = Set(before.things.map(\.id))
        return after.things.compactMap { t -> String? in
            if !old.contains(t.id) {
                var s = "add \(t.kind.rawValue) \(when(t.schedule))"
                if let d = t.deadline { s += " due \(d.day.iso)" + (d.time.map { " \($0.hhmm)" } ?? "") }
                if let w = t.work { s += " \(w.unit.rawValue) \(Int(w.total))" }
                if let a = t.after { s += " after \(a)" }
                return s
            }
            guard let o = before[t.id], o != t else { return nil }
            if o.state != t.state { return "\(t.id) \(t.state.rawValue)" }
            if o.schedule != t.schedule { return "\(t.id) \(when(t.schedule))" }
            if o.deadline != t.deadline { return "\(t.id) due \(t.deadline?.day.iso ?? "none")" }
            if let s = t.work?.share(on: today), o.work?.share(on: today) != s { return "\(t.id) today \(s.status.rawValue) \(s.done)" }
            if o.remindMinutes != t.remindMinutes { return "\(t.id) remind \(t.remindMinutes.map(String.init) ?? "default")" }
            if o.after != t.after { return "\(t.id) after \(t.after?.rawValue ?? "none")" }
            return nil
        }
    }

    // MARK: - Replaying a logged turn

    public struct Replay: Hashable, Codable, Sendable {
        public var model: String
        public var originalModel: String
        /// The end state's change equals the logged one (title-free facts).
        public var matches: Bool
        public var missing: [String]
        public var extra: [String]
        public var end: String
        public var finalWords: String?
        public var rounds: Int
        public var usage: Usage
    }

    /// Runs a logged turn again (live) and compares where his things end up with where they ended then.
    public static func replay(_ bundle: TurnBundle, key: String, transport: any Transport, config: AgentConfig = .init()) async -> Replay {
        let r = await Agent(transport: transport, config: config).replay(bundle, key: key)
        let today = Day(iso: bundle.day) ?? Day(ordinal: 0)
        let want = facts(from: bundle.startState, to: bundle.endState, today: today)
        let got = facts(from: bundle.startState, to: r.conversation.workingState, today: today)
        var extra = got, missing: [String] = []
        for w in want { if let i = extra.firstIndex(of: w) { extra.remove(at: i) } else { missing.append(w) } }
        var end: String, words: String?
        switch r.outcome {
        case .success(.reply(let t)): end = "reply"; words = t
        case .success(.ask(let q, _)): end = "ask"; words = q
        case .success(.proposal(_, let l, _)): end = "proposal"; words = l
        case .failure(let f): end = "failure:" + TraceLog.code(f)
        }
        let usage = r.usage.reduce(Usage()) { Usage(input: $0.input + $1.input, output: $0.output + $1.output, cacheWrite: $0.cacheWrite + $1.cacheWrite, cacheRead: $0.cacheRead + $1.cacheRead) }
        return Replay(model: config.models.agent.id, originalModel: bundle.model, matches: missing.isEmpty && extra.isEmpty && end == bundle.end,
                      missing: missing, extra: extra, end: end, finalWords: words, rounds: r.usage.count, usage: usage)
    }
}

/// The model's answers of a case, in order, as Messages API responses.
public actor ScriptedTransport: Transport {
    private var replies: [[JSONValue]]

    public init(_ replies: [[JSONValue]]) { self.replies = replies }

    public func send(_ request: HTTPRequest) async throws(TransportError) -> HTTPResponse {
        guard !replies.isEmpty else { throw .other("the script has no more answers") }
        let blocks = replies.removeFirst()
        let tools = blocks.contains { if case .object(let o) = $0 { return o["type"] == .string("tool_use") } else { return false } }
        // Scripts may leave out the ids of tool calls.
        let content: [JSONValue] = blocks.enumerated().map { i, b in
            guard case .object(var o) = b, o["type"] == .string("tool_use"), o["id"] == nil else { return b }
            o["id"] = .string("s\(replies.count)-\(i)")
            return .object(o)
        }
        return HTTPResponse(status: 200, body: Agent.encode(.object([
            "type": .string("message"), "role": .string("assistant"), "stop_reason": .string(tools ? "tool_use" : "end_turn"),
            "usage": .object(["input_tokens": .number(1500), "output_tokens": .number(200),
                              "cache_creation_input_tokens": .number(0), "cache_read_input_tokens": .number(1500)]),
            "content": .array(content),
        ])))
    }
}

/// Counts requests and tokens on the way through.
actor Metered: Transport {
    let base: any Transport
    let clock: @Sendable () -> TimeInterval
    private(set) var count = 0
    private(set) var usage = Usage()
    /// Request bodies' latest tool results and the responses' content, as short lines. Never headers.
    private(set) var transcript: [String] = []
    private(set) var thinkingBlocks = 0
    /// For calls that carry a span and `when_said` / `deadline_said`: how many said phrases sit inside the span.
    private(set) var saidInside = 0
    private(set) var saidOutside: [String] = []

    init(_ base: any Transport, clock: @escaping @Sendable () -> TimeInterval) {
        self.base = base
        self.clock = clock
    }

    func send(_ request: HTTPRequest) async throws(TransportError) -> HTTPResponse {
        sent(request)
        let r = try await base.send(request)
        note(r.body)
        return r
    }

    /// Passes the pieces on as they come, and reads the whole answer once the stream has ended.
    func stream(_ request: HTTPRequest) async throws(TransportError) -> HTTPStream {
        sent(request)
        let s = try await base.stream(request)
        let ok = (200..<300).contains(s.status)
        let pieces = s.chunks
        return HTTPStream(status: s.status, headers: s.headers, chunks: AsyncThrowingStream { c in
            let reading = Task {
                var assembler = StreamAssembler()
                do {
                    for try await piece in pieces {
                        // Counted before the agent sees the last event: it stops reading there.
                        if ok, case .message(let m)? = assembler.feed(piece).end { self.note(Agent.encode(m)) }
                        c.yield(piece)
                    }
                    if ok, case .whole(let d) = assembler.finish() { self.note(d) }
                    c.finish()
                } catch {
                    c.finish(throwing: error)
                }
            }
            c.onTermination = { _ in reading.cancel() }
        })
    }

    private func short(_ v: JSONValue?) -> String {
        guard let v else { return "" }
        if case .string(let t) = v { return String(t.prefix(400)) }
        return String(decoding: Agent.encode(v), as: UTF8.self).prefix(400).description
    }

    private func sent(_ request: HTTPRequest) {
        count += 1
        if let b = request.body, case .object(let req)? = JSONValue.parse(b), case .array(let ms)? = req["messages"],
           case .object(let last)? = ms.last, case .array(let blocks)? = last["content"] {
            for case .object(let x) in blocks where x["type"] == .string("tool_result") { transcript.append("  result: " + short(x["content"])) }
        }
        transcript.append("request \(count)")
    }

    private func note(_ body: Data) {
        if case .object(let root)? = JSONValue.parse(body) {
            if let u = Usage.from(root["usage"]) {
                usage.input += u.input; usage.output += u.output; usage.cacheRead += u.cacheRead; usage.cacheWrite += u.cacheWrite
            }
            if case .array(let blocks)? = root["content"] {
                for case .object(let x) in blocks {
                    switch x["type"] {
                    case .string("text")?: transcript.append("  text: " + short(x["text"]))
                    case .string("tool_use")?:
                        transcript.append("  call \(short(x["name"])) " + short(x["input"]))
                        if case .object(let input)? = x["input"], case .string(let span)? = input["span"] {
                            for f in ["when_said", "deadline_said"] {
                                guard case .string(let said)? = input[f] else { continue }
                                if span.lowercased().contains(said.lowercased()) { saidInside += 1 } else { saidOutside.append("\(said) | \(span)") }
                            }
                        }
                    case .string("thinking")?, .string("redacted_thinking")?: thinkingBlocks += 1
                    default: break
                    }
                }
            }
        }
    }
}
