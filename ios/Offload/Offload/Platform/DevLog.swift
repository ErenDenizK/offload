import Foundation
import OffloadKit

/// The developer log: every request and response body of the agent (never headers: they carry the key), and one
/// self-contained bundle per turn, on the device only: Application Support/Offload/devlog/. Ring-capped by count and
/// bytes (oldest go first); file protection complete until first user authentication, so it can be pulled from a
/// locked phone (BUILD_LOG.md, "Developer log"). It holds his words and things in full: never in the repo.
/// Settings → Tanılama "Geliştirici kaydı"; on by default in Debug builds, off in Release.
/// Survives installs and sample days; only "Bütün verileri sil" removes it.
final class DevLog: @unchecked Sendable {
    static let shared = DevLog()
    static let enabledKey = "devLogEnabled"
    static let maxFiles = 300
    static let maxBytes = 40 * 1024 * 1024

    static var dir: URL? {
        try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            .appendingPathComponent("Offload", isDirectory: true).appendingPathComponent("devlog", isDirectory: true)
    }

    /// Read on every write (UserDefaults is thread-safe), so the switch takes effect at once.
    static var enabled: Bool {
        get {
            #if DEBUG
            return UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
            #else
            return UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? false
            #endif
        }
        set { UserDefaults.standard.set(newValue, forKey: enabledKey) }
    }

    private let queue = DispatchQueue(label: "offload.devlog")
    private var seq = 0

    private static let stamp: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyyMMdd'T'HHmmss.SSS'Z'"
        return f
    }()

    private static var encoder: JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys, .prettyPrinted, .withoutEscapingSlashes]
        e.dateEncodingStrategy = .iso8601
        return e
    }

    // MARK: What the agent delivers

    /// One request as it happened (written at once, so a turn that never finishes still leaves its rounds).
    func request(_ entry: DeveloperLogEntry) {
        guard Self.enabled else { return }
        let at = Date()
        queue.async { self.write(Request(at: at, error: Self.apiError(entry.responseBody), entry: entry),
                                 name: "\(entry.turn)-r\(entry.round).request", at: at) }
    }

    /// One whole turn, with a summary on top: rounds, latency, tokens, tools, how it ended, any API error.
    func turn(_ bundle: TurnBundle) {
        guard Self.enabled else { return }
        let at = Date()
        queue.async { self.write(Turn(at: at, summary: Summary(bundle), bundle: bundle), name: "\(bundle.utterance).turn", at: at) }
    }

    /// The developer's "bu yanlıştı" (Debug): flags the newest turn bundle with a small file beside it,
    /// `…-<utterance>.wrong.json` {at, turnFile, utterance}, so the evals can pick the flagged turns out. Returns the
    /// flagged utterance, or nil when there is no turn yet.
    @discardableResult
    func markLastWrong() -> String? {
        guard Self.enabled else { return nil }
        return queue.sync { () -> String? in
            guard let d = Self.dir, let names = try? FileManager.default.contentsOfDirectory(atPath: d.path),
                  let file = names.filter({ $0.hasSuffix(".turn.json") }).sorted().last else { return nil }
            // "<stamp>-<seq>-<utterance>.turn.json"
            let utterance = String(file.dropLast(".turn.json".count).split(separator: "-", maxSplits: 2).last ?? "")
            let at = Date()
            write(Wrong(at: at, turnFile: file, utterance: utterance), name: "\(utterance).wrong", at: at)
            return utterance
        }
    }

    struct Wrong: Codable { var at: Date; var turnFile: String; var utterance: String }

    /// A small diagnostic record (Debug): `<stamp>-<seq>-event-<name>.json` {at, name, values}.
    func event(_ name: String, _ values: [String: Double]) {
        guard Self.enabled else { return }
        let at = Date()
        queue.async { self.write(Event(at: at, name: name, values: values), name: "event-\(name)", at: at) }
    }

    struct Event: Codable { var at: Date; var name: String; var values: [String: Double] }

    /// "Bütün verileri sil": the whole folder.
    func erase() {
        queue.sync {
            guard let d = Self.dir else { return }
            try? FileManager.default.removeItem(at: d)
        }
    }

    // MARK: Files

    struct APIError: Codable { var type: String?; var message: String? }

    struct Request: Codable {
        var at: Date
        /// The API's error (type and message) when the response carried one.
        var error: APIError?
        var entry: DeveloperLogEntry
    }

    struct Summary: Codable {
        var utterance: String
        var end: String
        var rounds: Int
        var latencyMs: [Int]
        var totalLatencyMs: Int
        var statuses: [Int?]
        var tokens: Usage
        var tools: [String]
        var toolErrors: Int
        var applied: Int
        var undid: Bool
        var model: String
        var effort: String
        var promptVersion: String
        var errors: [APIError]
        var transportErrors: [String]

        init(_ b: TurnBundle) {
            utterance = b.utterance
            end = b.end
            rounds = b.requests.count
            latencyMs = b.requests.map(\.latencyMs)
            totalLatencyMs = latencyMs.reduce(0, +)
            statuses = b.requests.map(\.status)
            tokens = b.usage.reduce(Usage()) { Usage(input: $0.input + $1.input, output: $0.output + $1.output,
                                                     cacheWrite: $0.cacheWrite + $1.cacheWrite, cacheRead: $0.cacheRead + $1.cacheRead) }
            tools = b.toolCalls.map(\.name)
            toolErrors = b.toolCalls.filter(\.isError).count
            applied = b.applied.count
            undid = b.undid
            model = b.model
            effort = b.effort
            promptVersion = b.promptVersion
            errors = b.requests.compactMap { DevLog.apiError($0.responseBody) }
            transportErrors = b.requests.compactMap(\.transportError)
        }
    }

    struct Turn: Codable {
        var at: Date
        var summary: Summary
        var bundle: TurnBundle
    }

    static func apiError(_ body: String?) -> APIError? {
        guard let body, let o = try? JSONSerialization.jsonObject(with: Data(body.utf8)) as? [String: Any],
              let e = o["error"] as? [String: Any] else { return nil }
        return APIError(type: e["type"] as? String, message: e["message"] as? String)
    }

    private func write(_ value: some Encodable, name: String, at: Date) {
        guard let d = Self.dir, let data = try? Self.encoder.encode(value) else { return }
        let fm = FileManager.default
        try? fm.createDirectory(at: d, withIntermediateDirectories: true)
        seq = (seq + 1) % 1000
        let safe = name.replacingOccurrences(of: "/", with: "_")
        let url = d.appendingPathComponent("\(Self.stamp.string(from: at))-\(String(format: "%03d", seq))-\(safe).json")
        try? data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        trim(d)
    }

    /// Oldest first (names start with a UTC stamp) until within both caps.
    private func trim(_ d: URL) {
        let fm = FileManager.default
        guard let names = try? fm.contentsOfDirectory(atPath: d.path) else { return }
        var files = names.filter { $0.hasSuffix(".json") }.sorted().map { n -> (URL, Int) in
            let u = d.appendingPathComponent(n)
            return (u, (try? fm.attributesOfItem(atPath: u.path)[.size] as? Int) ?? 0)
        }
        var bytes = files.reduce(0) { $0 + $1.1 }
        while files.count > Self.maxFiles || (bytes > Self.maxBytes && files.count > 1) {
            let (u, s) = files.removeFirst()
            try? fm.removeItem(at: u)
            bytes -= s
        }
    }

    /// For Tanılama: how many files and how large.
    var footprint: String {
        guard let d = Self.dir, let names = try? FileManager.default.contentsOfDirectory(atPath: d.path) else { return "empty" }
        let bytes = names.reduce(0) { $0 + ((try? FileManager.default.attributesOfItem(atPath: d.appendingPathComponent($1).path)[.size] as? Int) ?? 0) }
        return "\(names.count) files, \(bytes / 1024) KB"
    }
}
