import Foundation
import OffloadCore

/// The core's state, the offline queue and the usage log in one JSON file, written atomically.
/// Chosen over SwiftData for the slice: plain Foundation, so it is tested here on Linux, and the
/// core's types are already `Codable` (decision log §45).
public struct SnapshotStore: Sendable {
    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    /// `Application Support/Offload/snapshot.json` in the app's container.
    public static func appDefault() throws -> SnapshotStore {
        let base = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        return SnapshotStore(url: base.appendingPathComponent("Offload", isDirectory: true).appendingPathComponent("snapshot.json"))
    }

    public enum LoadResult: Sendable {
        case empty
        case loaded(Snapshot)
        /// The file exists but cannot be read; it is kept aside, never overwritten silently.
        case unreadable(keptAt: URL)
        /// The file is there but could not be read now (protected data while the phone is locked).
        /// Nothing was moved and nothing may be saved over it: load again later.
        case notYetReadable
    }

    /// `save` refuses to write over a file that is there and cannot be read.
    public struct ExistingFileNotReadable: Error, Hashable, Sendable {}

    /// Only a definite "no such file" counts as no file; any other read error means the file may be there.
    private static func isMissing(_ error: Error) -> Bool {
        (error as? CocoaError)?.code == .fileReadNoSuchFile
    }

    public func load() -> LoadResult {
        let data: Data
        do { data = try Data(contentsOf: url) } catch { return Self.isMissing(error) ? .empty : .notYetReadable }
        do {
            // Checked by the core's strict parser first: Foundation's decoder traps on some damaged bytes on Linux.
            if case .failure(let problem) = JSONValue.read(data, maxBytes: .max) { throw problem }
            return .loaded(try JSONDecoder.offload.decode(Snapshot.self, from: data))
        } catch {
            let aside = url.deletingLastPathComponent().appendingPathComponent("snapshot-unreadable-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: url, to: aside)
            return .unreadable(keptAt: aside)
        }
    }

    public func save(_ snapshot: Snapshot) throws {
        // Never over a file that cannot be read now (mapped: the file is opened, not read through).
        do { _ = try Data(contentsOf: url, options: .alwaysMapped) } catch where !Self.isMissing(error) { throw ExistingFileNotReadable() }
        catch {}
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let data = try JSONEncoder.offload.encode(snapshot)
        #if os(iOS)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: url, options: [.atomic])
        #endif
    }

    /// "Bütün verileri sil": the store's own file goes, and the unreadable copies it kept aside.
    /// Nothing else in the folder is touched (the app keeps other files beside it).
    public func erase() throws {
        let fm = FileManager.default
        if fm.fileExists(atPath: url.path) { try fm.removeItem(at: url) }
        let dir = url.deletingLastPathComponent()
        for name in (try? fm.contentsOfDirectory(atPath: dir.path)) ?? [] where name.hasPrefix("snapshot-unreadable-") && name.hasSuffix(".json") {
            try fm.removeItem(at: dir.appendingPathComponent(name))
        }
    }
}

extension Snapshot {
    /// The parts "Hepsini bir dosyaya al" holds: his things, his waiting words, and what the bot keeps about
    /// him when there is any. Nothing else: no cost log, no turn trace, no bot line (the key is never in a snapshot).
    private struct Export: Encodable {
        let state: OffloadState
        let queue: OfflineQueue
        let knows: Knows?
    }

    /// The export file. It has the snapshot's shape, so it reads back as one; without anything kept about
    /// him it holds `state` and `queue` only.
    public func exportData() throws -> Data {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        e.dateEncodingStrategy = .iso8601
        return try e.encode(Export(state: state, queue: queue, knows: knows))
    }
}

extension JSONEncoder {
    static var offload: JSONEncoder {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys]
        e.dateEncodingStrategy = .iso8601
        return e
    }
}

extension JSONDecoder {
    static var offload: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }
}
