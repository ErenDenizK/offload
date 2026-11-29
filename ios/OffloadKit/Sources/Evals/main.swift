import Foundation
import OffloadCore
import OffloadKit

// Offload evals. From ios/OffloadKit:
//   swift run Evals                                  canned answers (no network, as in CI)
//   ANTHROPIC_API_KEY=... swift run Evals --live     the real API with the key from the environment
// Options: --cases <file.jsonl> (default Evals/cases.jsonl), --json <out.json> (the scorecard as JSON).
// The key is read from the environment only, passed to the request header, and never printed or written.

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
    key = k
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
