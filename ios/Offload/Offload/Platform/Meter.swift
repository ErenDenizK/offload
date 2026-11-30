import Foundation
import OffloadKit

/// The usage meter (calls, spend) and the trace, kept in one file that does not belong to any snapshot:
/// Application Support/Offload/meter.json. Every Session the app makes takes them from here, so neither an install
/// that changes the snapshot's shape nor a sample day being loaded, reset or removed starts the meter again.
/// Written with every persist; file protection complete until first user authentication (pullable while locked).
enum Meter {
    struct File: Codable {
        var usage: UsageLog
        var trace: TraceLog?
    }

    /// Dates as ISO 8601 (the kit's own coders are internal to it).
    static var encoder: JSONEncoder { let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; return e }
    static var decoder: JSONDecoder { let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d }

    static var url: URL? {
        try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            .appendingPathComponent("Offload", isDirectory: true).appendingPathComponent("meter.json")
    }

    static func load() -> File? {
        guard let u = url, let d = try? Data(contentsOf: u) else { return nil }
        return try? decoder.decode(File.self, from: d)
    }

    static func save(usage: UsageLog, trace: TraceLog) {
        guard let u = url, let d = try? encoder.encode(File(usage: usage, trace: trace)) else { return }
        try? FileManager.default.createDirectory(at: u.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? d.write(to: u, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    /// First launch with this file: the larger of the meters found in the snapshots (by calls, then records).
    static func migrate(from snapshots: [Snapshot]) -> File {
        let best = snapshots.max { a, b in
            (a.usage.calls, a.trace?.records.count ?? 0) < (b.usage.calls, b.trace?.records.count ?? 0)
        }
        return File(usage: best?.usage ?? UsageLog(), trace: best?.trace)
    }

    /// The snapshot with the meter's usage and trace in place of its own.
    static func inject(_ file: File, into snapshot: Snapshot) -> Snapshot {
        var s = snapshot
        s.usage = file.usage
        if let t = file.trace { s.trace = t }
        return s
    }
}
