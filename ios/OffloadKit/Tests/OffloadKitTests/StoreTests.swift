import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

private func tempStore() -> SnapshotStore {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("offloadkit-\(UUID().uuidString)", isDirectory: true)
    return SnapshotStore(url: dir.appendingPathComponent("Offload").appendingPathComponent("snapshot.json"))
}

@Test func snapshotSavesAndLoads() throws {
    let store = tempStore()
    guard case .empty = store.load() else { Issue.record("expected empty"); return }
    var queue = OfflineQueue()
    queue.hold("yarın bankaya", at: date("2026-11-28", "12:40"))
    var usage = UsageLog()
    usage.record(Usage(input: 1000, output: 100), at: date("2026-11-28", "12:41"))
    let snap = Snapshot(state: try sampleState(), queue: queue, usage: usage, line: .failure(.offline))
    try store.save(snap)
    guard case .loaded(let back) = store.load() else { Issue.record("not loaded"); return }
    #expect(back == snap)
    try store.erase()
    guard case .empty = store.load() else { Issue.record("not erased"); return }
}

@Test func anUnreadableFileIsKeptAsideNotOverwritten() throws {
    let store = tempStore()
    try FileManager.default.createDirectory(at: store.url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try Data("{broken".utf8).write(to: store.url)
    guard case .unreadable(let aside) = store.load() else { Issue.record("expected unreadable"); return }
    #expect(FileManager.default.fileExists(atPath: aside.path))
    #expect(!FileManager.default.fileExists(atPath: store.url.path))
    try store.erase()
}

@Test func usageCostEstimate() {
    // 1,500 cached + 1,500 fresh input, 300 output on Haiku 5.5 (the tech note's estimate per call).
    let u = Usage(input: 1500, output: 300, cacheWrite: 0, cacheRead: 1500)
    let cost = Pricing.haiku.cost(u)
    #expect(abs(cost - 0.0003150) < 1e-9)
    var log = UsageLog()
    for i in 0..<(UsageLog.limit + 5) { log.record(u, at: Date(timeIntervalSince1970: Double(i))) }
    #expect(log.entries.count == UsageLog.limit)
    #expect(log.calls == UsageLog.limit + 5)
    #expect(abs(log.totalCostUSD - cost * Double(UsageLog.limit + 5)) < 1e-9)
    #expect(log.total.cacheRead == 1500 * (UsageLog.limit + 5))
}

@Test func queueHoldsInOrderAndSetsAside() {
    var q = OfflineQueue()
    let a = q.hold("bir", at: Date(timeIntervalSince1970: 1))
    let b = q.hold("iki", at: Date(timeIntervalSince1970: 2))
    #expect(q.first == a && a.id != b.id)
    q.markAttempt(a.id)
    #expect(q.item(a.id)?.attempts == 1)
    q.setAside(a.id)
    #expect(q.first == b && q.setAside.map(\.text) == ["bir"])
    q.remove(b.id)
    #expect(q.isEmpty)
    let c = q.hold("üç", at: Date(timeIntervalSince1970: 3))
    #expect(c.id > b.id, "ids are never reused")
}

@Test func typedEngineStreamsAndEndsWithFinal() async throws {
    let engine = TypedEngine()
    let stream = try await engine.start()
    await engine.type("annemi")
    await engine.type("annemi ara")
    await engine.stop()
    var seen: [SpeechUpdate] = []
    for await u in stream { seen.append(u) }
    #expect(seen == [.partial("annemi"), .partial("annemi ara"), .final("annemi ara")])
}

@Test func damagedBytesAreKeptAsideInsteadOfTrapping() throws {
    // Foundation's decoder traps on bytes like these on Linux; the core's parser refuses them first.
    let store = tempStore()
    try FileManager.default.createDirectory(at: store.url.deletingLastPathComponent(), withIntermediateDirectories: true)
    var bytes = Data(#"{"state":{"things":[{"title":""#.utf8)
    bytes.append(contentsOf: [0xFF, 0x00, 0xC3])
    bytes.append(contentsOf: Array(#""}]}}"#.utf8))
    try bytes.write(to: store.url)
    guard case .unreadable = store.load() else { Issue.record("expected unreadable"); return }
}
