import Foundation

/// A transcript kept before it is understood. Every utterance is written here before the call, so a
/// lost network, a missing key or a closed app never loses what he said.
public struct HeldTranscript: Hashable, Codable, Sendable, Identifiable {
    public var id: Int
    public var text: String
    /// When it was said: the call uses this as "now", so "yarın" means the day after he said it.
    public var saidAt: Date
    public var attempts: Int

    init(id: Int, text: String, saidAt: Date, attempts: Int) {
        self.id = id
        self.text = text
        self.saidAt = saidAt
        self.attempts = attempts
    }

    /// The words, their id and when they were said must be there; the rest falls back.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        text = try c.decode(String.self, forKey: .text)
        saidAt = try c.decode(Date.self, forKey: .saidAt)
        attempts = (try? c.decode(Int.self, forKey: .attempts)) ?? 0
    }
}

public struct OfflineQueue: Hashable, Codable, Sendable {
    /// Waiting to be placed, oldest first.
    public private(set) var waiting: [HeldTranscript] = []
    /// Could not be placed and were set aside by him (words never vanish without a trace).
    public private(set) var setAside: [HeldTranscript] = []
    private var nextID = 1

    public init() {}

    /// Lenient: every held item that decodes is kept (one damaged item does not take the others with it),
    /// and the counter is never below the ids that were read.
    public init(from decoder: Decoder) throws {
        struct Item: Decodable {
            var value: HeldTranscript?
            init(from decoder: Decoder) throws { value = try? HeldTranscript(from: decoder) }
        }
        let c = try decoder.container(keyedBy: CodingKeys.self)
        waiting = ((try? c.decode([Item].self, forKey: .waiting)) ?? []).compactMap(\.value)
        setAside = ((try? c.decode([Item].self, forKey: .setAside)) ?? []).compactMap(\.value)
        nextID = (try? c.decode(Int.self, forKey: .nextID)) ?? 1
        reserveIDs(through: (waiting + setAside).map(\.id).max() ?? 0)
    }

    /// The last id handed out (0 before the first).
    var lastID: Int { nextID - 1 }

    /// Ids up to and including `id` are never handed out (again).
    mutating func reserveIDs(through id: Int) {
        nextID = max(nextID, id + 1)
    }

    public var isEmpty: Bool { waiting.isEmpty }
    public var first: HeldTranscript? { waiting.first }

    @discardableResult
    public mutating func hold(_ text: String, at date: Date) -> HeldTranscript {
        let item = HeldTranscript(id: nextID, text: text, saidAt: date, attempts: 0)
        nextID += 1
        waiting.append(item)
        return item
    }

    public mutating func markAttempt(_ id: Int) {
        if let i = waiting.firstIndex(where: { $0.id == id }) { waiting[i].attempts += 1 }
    }

    /// Placed: gone from the queue.
    public mutating func remove(_ id: Int) {
        waiting.removeAll { $0.id == id }
    }

    /// Not placeable as said: kept aside, not retried.
    public mutating func setAside(_ id: Int) {
        guard let i = waiting.firstIndex(where: { $0.id == id }) else { return }
        setAside.append(waiting.remove(at: i))
    }

    public func item(_ id: Int) -> HeldTranscript? { waiting.first { $0.id == id } }
}
