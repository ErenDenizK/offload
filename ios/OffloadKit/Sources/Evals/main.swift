import Foundation
import OffloadCore
import OffloadKit

// Offload evals. From ios/OffloadKit:
//   swift run Evals                                  canned answers (no network, as in CI)
//   ANTHROPIC_API_KEY=... swift run Evals --live     the real API with the key from the environment
// Options: --cases <file.jsonl> (default Evals/cases.jsonl), --json <out.json> (the scorecard as JSON).
// The key is read from the environment only, passed to the request header, and never printed or written.

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// One tiny direct call before a live run, so a failure says WHY: the HTTP status and the API's own
/// error type and message. Prints facts about the key's shape, never the key.
func preflight(key: String) async {
    let config = InterpreterConfig()
    print("preflight: key length \(key.count), starts with sk-ant-: \(key.hasPrefix("sk-ant-")), has inner whitespace: \(key.contains(where: { $0.isWhitespace }))")
    for version in [config.apiVersion, "2023-06-01"] {
        var r = URLRequest(url: config.baseURL.appendingPathComponent("v1/messages"))
        r.httpMethod = "POST"
        r.timeoutInterval = 30
        r.setValue(key, forHTTPHeaderField: "x-api-key")
        r.setValue(version, forHTTPHeaderField: "anthropic-version")
        r.setValue("application/json", forHTTPHeaderField: "content-type")
        r.httpBody = Data(#"{"model":"\#(config.model)","max_tokens":8,"messages":[{"role":"user","content":"hi"}]}"#.utf8)
        do {
            let (data, resp) = try await URLSession.shared.data(for: r)
            let status = (resp as? HTTPURLResponse)?.statusCode ?? -1
            var detail = ""
            if case .object(let root)? = JSONValue.parse(data), case .object(let e)? = root["error"] {
                if case .string(let t)? = e["type"] { detail += " type=\(t)" }
                if case .string(let m)? = e["message"] { detail += " message=\(m.prefix(200))" }
            }
            print("preflight: anthropic-version \(version), model \(config.model): HTTP \(status)\(detail)")
            if status == 200 { break }
        } catch {
            print("preflight: anthropic-version \(version): transport error \(error.localizedDescription)")
        }
    }
}

let args = CommandLine.arguments
func value(_ flag: String) -> String? { args.firstIndex(of: flag).flatMap { $0 + 1 < args.count ? args[$0 + 1] : nil } }

let packageDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
let casesURL = value("--cases").map { URL(fileURLWithPath: $0) } ?? packageDir.appendingPathComponent("Evals/cases.jsonl")
guard let text = try? String(contentsOf: casesURL, encoding: .utf8) else {
    print("cannot read \(casesURL.path)")
    exit(2)
}
let cases = EvalRunner.load(text)

var key: String?
if args.contains("--live") {
    guard let k = ProcessInfo.processInfo.environment["ANTHROPIC_API_KEY"], !k.isEmpty else {
        print("--live needs ANTHROPIC_API_KEY in the environment")
        exit(2)
    }
    key = k.trimmingCharacters(in: .whitespacesAndNewlines)
    await preflight(key: key!)
}
let live: (any Transport)? = key == nil ? nil : URLSessionTransport()
let measured = key != nil
let clock: @Sendable () -> TimeInterval = { measured ? ProcessInfo.processInfo.systemUptime : 0 }
let card = await EvalRunner.run(cases, key: key, live: live, clock: clock)
print(card.text, terminator: "")
if let out = value("--json") {
    let e = JSONEncoder()
    e.outputFormatting = [.sortedKeys, .prettyPrinted]
    try? e.encode(card).write(to: URL(fileURLWithPath: out))
}
