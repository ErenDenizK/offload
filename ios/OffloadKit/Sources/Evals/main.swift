import Foundation
import OffloadCore
import OffloadKit

// Offload evals. From ios/OffloadKit:
//   swift run Evals                                  scripted model answers (no network, as in CI)
//   ANTHROPIC_API_KEY=... swift run Evals --live     the real API with the key from the environment
// Options: --cases <file.jsonl> (default Evals/cases.jsonl), --json <out.json> (the scorecard as JSON),
//   --runs N (each case N times; it passes only N of N; default 1, live 3), --model sonnet|haiku|<id>,
//   --effort low|medium|high (default medium), --no-thinking (sends thinking disabled; a measurement), --says-less (his talk level "Az"),
//   --bot-name <name> (the name he gave the bot), --memory (every case with the bot's memory on, to see that
//   the other cases hold with its prompt section and tools; the k cases turn it on themselves), --relations (the same
//   for things said in order: its prompt section and the after field; the r cases turn it on themselves), --no-quiet-end (the results of plain
//   captures go back to the model for a line, as before decision log 83),
//   --propose-held (a message whose one action was held for his yes ends as a proposal made by code; off by default), --keep-transcripts (live: every run's transcript, not only the failed ones),
//   --transcripts <file> (live: the failed runs' tool calls and text;
//   default Evals/out/transcripts_<model>_<effort>.txt, gitignored),
//   --replay <bundle.json> (run one logged turn again live and compare the end state; with --model),
//   --stream (stream the requests and print time to first event, to the first tool name and to the end),
//   --max-usd <dollars> (start no further run once the cost so far has reached it),
//   --warm (live: one cache warm-up before each run, as the app sends when the mic opens; `AgentConfig.warmCache`),
//   --cold-gap <seconds> (live: wait this long before each run, so the 5-minute cache has run out; 310 for a cold
//   start. With --stream the card's "first request of each run" line then compares with and without --warm),
//   --only <id,id> (only these cases; with --runs 5 an unstable case is re-run cheaply; each line shows passes/runs).
// The key is read from the environment only, passed to the request header, and never printed or written.

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// One tiny direct call before a live run, so a failure says WHY: the HTTP status and the API's own
/// error type and message. Prints facts about the key's shape, never the key.
func preflight(key: String, config: AgentConfig) async {
    print("preflight: key length \(key.count), starts with sk-ant-: \(key.hasPrefix("sk-ant-")), has inner whitespace: \(key.contains(where: { $0.isWhitespace }))")
    for version in [config.apiVersion, "2023-06-01"] {
        var r = URLRequest(url: config.baseURL.appendingPathComponent("v1/messages"))
        r.httpMethod = "POST"
        r.timeoutInterval = 30
        r.setValue(key, forHTTPHeaderField: "x-api-key")
        r.setValue(version, forHTTPHeaderField: "anthropic-version")
        r.setValue("application/json", forHTTPHeaderField: "content-type")
        r.httpBody = Data(#"{"model":"\#(config.models.agent.id)","max_tokens":8,"messages":[{"role":"user","content":"hi"}]}"#.utf8)
        do {
            let (data, resp) = try await URLSession.shared.data(for: r)
            let status = (resp as? HTTPURLResponse)?.statusCode ?? -1
            var detail = ""
            if case .object(let root)? = JSONValue.parse(data), case .object(let e)? = root["error"] {
                if case .string(let t)? = e["type"] { detail += " type=\(t)" }
                if case .string(let m)? = e["message"] { detail += " message=\(m.prefix(200))" }
            }
            print("preflight: anthropic-version \(version), model \(config.models.agent.id): HTTP \(status)\(detail)")
            if status == 200 { break }
        } catch {
            print("preflight: anthropic-version \(version): transport error \(error.localizedDescription)")
        }
    }
}

let args = CommandLine.arguments
func value(_ flag: String) -> String? { args.firstIndex(of: flag).flatMap { $0 + 1 < args.count ? args[$0 + 1] : nil } }

var config = AgentConfig()
switch value("--model") {
case nil, "haiku"?: config.models = .haiku
case "sonnet"?: config.models = .testing
case let id?: config.models.agent.id = id
}
if let e = value("--effort") { config.models.agent.effort = e }
if args.contains("--no-thinking") { config.models.agent.thinking = false }
config.streaming = args.contains("--stream")
config.saysLess = args.contains("--says-less")
if let n = value("--bot-name") { config.botName = n }
if args.contains("--no-quiet-end") { config.quietEnd = false }
if args.contains("--propose-held") { config.proposeHeld = true }
if args.contains("--memory") { config.memory = true }
if args.contains("--relations") { config.relations = true }
if args.contains("--warm") { config.warmCache = true }
let maxUSD = value("--max-usd").flatMap(Double.init)

func environmentKey() -> String {
    guard let k = ProcessInfo.processInfo.environment["ANTHROPIC_API_KEY"], !k.isEmpty else {
        print("this needs ANTHROPIC_API_KEY in the environment")
        exit(2)
    }
    return k.trimmingCharacters(in: .whitespacesAndNewlines)
}

let encoder = JSONEncoder()
encoder.outputFormatting = [.sortedKeys, .prettyPrinted]

/// The app's developer log stores a turn as {summary, bundle}; a bare bundle is read too.
struct WrappedBundle: Decodable { let bundle: TurnBundle }

if let path = value("--replay") {
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)), let bundle = (try? JSONDecoder().decode(TurnBundle.self, from: data)) ?? (try? JSONDecoder().decode(WrappedBundle.self, from: data))?.bundle else {
        print("cannot read a turn bundle from \(path)")
        exit(2)
    }
    let r = await EvalRunner.replay(bundle, key: environmentKey(), transport: URLSessionTransport(), config: config)
    print("replay \(bundle.utterance) · logged on \(r.originalModel) · now \(r.model) · \(r.matches ? "same end state" : "DIFFERENT end state")")
    print("ended with \(r.end) (logged: \(bundle.end)) in \(r.rounds) requests")
    for m in r.missing { print("  missing: \(m)") }
    for x in r.extra { print("  extra:   \(x)") }
    if let out = value("--json") { try? encoder.encode(r).write(to: URL(fileURLWithPath: out)) }
    exit(r.matches ? 0 : 1)
}

let packageDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
let casesURL = value("--cases").map { URL(fileURLWithPath: $0) } ?? packageDir.appendingPathComponent("Evals/cases.jsonl")
guard let text = try? String(contentsOf: casesURL, encoding: .utf8) else {
    print("cannot read \(casesURL.path)")
    exit(2)
}
let cases = EvalRunner.select(EvalRunner.load(text), only: value("--only"))

var key: String?
if args.contains("--live") {
    key = environmentKey()
    await preflight(key: key!, config: config)
}
let live: (any Transport)? = key == nil ? nil : URLSessionTransport()
let measured = key != nil
let clock: @Sendable () -> TimeInterval = { measured ? ProcessInfo.processInfo.systemUptime : 0 }
let runs = value("--runs").flatMap { Int($0) } ?? (measured ? 3 : 1)
let card = await EvalRunner.run(cases, key: key, live: live, config: config, runs: runs, clock: clock, maxCostUSD: maxUSD, keepTranscripts: args.contains("--keep-transcripts"),
                                 coldGap: value("--cold-gap").flatMap(Double.init) ?? 0)
print(card.text, terminator: "")
if let out = value("--json") { try? encoder.encode(card).write(to: URL(fileURLWithPath: out)) }
let thinking = card.cases.compactMap(\.thinkingBlocks).reduce(0, +)
if measured { print("thinking blocks in responses: \(thinking)") }
let inside = card.cases.compactMap { $0.saidInSpan?[0] }.reduce(0, +), outside = card.cases.compactMap { $0.saidInSpan?[1] }.reduce(0, +)
print("said words inside the call's span: \(inside) yes, \(outside) no")
for c in card.cases { for o in c.saidOutside ?? [] { print("  not inside \(c.id): \(o)") } }
let failedRuns = card.cases.compactMap { c in c.transcripts.map { (c.id, $0) } }
if measured, !failedRuns.isEmpty {
    let out = value("--transcripts").map { URL(fileURLWithPath: $0) }
        ?? packageDir.appendingPathComponent("Evals/out/transcripts_\(config.models.agent.id)_\(config.models.agent.effort).txt")
    try? FileManager.default.createDirectory(at: out.deletingLastPathComponent(), withIntermediateDirectories: true)
    let text = failedRuns.flatMap { id, runs in runs.enumerated().flatMap { ["== \(id) failed run \($0.offset + 1)"] + $0.element } }
    try? (text.joined(separator: "\n") + "\n").write(to: out, atomically: true, encoding: .utf8)
    print("transcripts: \(out.path)")
}
