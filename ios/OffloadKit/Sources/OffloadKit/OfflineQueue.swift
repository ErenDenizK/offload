import Foundation

/// A transcript kept before it is understood. Every utterance is written here before the call, so a
/// lost network, a missing key or a closed app never loses what he said.
public struct HeldTranscript: Hashable, Codable, Sendable, Identifiable {
    public var id: Int
    public var text: String
    /// When it was said: the call uses this as "now", so "yarın" means the day after he said it.
    public var saidAt: Date
    public var attempts: Int
}

public struct OfflineQueue: Hashable, Codable, Sendable {
    /// Waiting to be placed, oldest first.
    public private(set) var waiting: [HeldTranscript] = []
    /// Could not be placed and were set aside by him (words never vanish without a trace).
    public private(set) var setAside: [HeldTranscript] = []
    private var nextID = 1

    public init() {}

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
