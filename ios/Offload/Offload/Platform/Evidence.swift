import Foundation
import OffloadKit

/// Per-utterance evidence for diagnosis, pullable from the phone while it is locked (file protection: complete until
/// first user authentication): route, op kinds and counts, refusal codes, error, call latencies. Codes and field
/// names only, never words. Written with every persist; the last `kept` utterances.
enum Evidence {
    static let kept = 30

    struct Entry: Codable {
        var at: Date
        var route: String?
        var why: String?
        var ops: [String: Int]
        var rejections: [String]
        var error: String?
        var calls: [String]
        var promptVersions: [String]
        var textLength: Int
        var language: String
        var proposal: String?
        var undoneAfter: Double?
    }

    static var file: URL? {
        try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
            .appendingPathComponent("Offload", isDirectory: true).appendingPathComponent("evidence.json")
    }

    static func write(_ log: TraceLog) {
        guard let f = file else { return }
        let entries = log.records.suffix(kept).map { r in
            Entry(at: r.at, route: r.route, why: r.why, ops: r.ops, rejections: r.rejections, error: r.error,
                  calls: r.calls.map { "\($0.path) \($0.latencyMs) ms" }, promptVersions: r.promptVersions,
                  textLength: r.textLength, language: r.language, proposal: r.proposal, undoneAfter: r.undoneAfter)
        }
        guard let d = try? JSONEncoder().encode(Array(entries)) else { return }
        try? FileManager.default.createDirectory(at: f.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? d.write(to: f, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    /// "Bütün verileri sil" only.
    static func erase() {
        if let f = file { try? FileManager.default.removeItem(at: f) }
    }
}
