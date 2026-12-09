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

@Test func eraseRemovesOnlyTheStoresOwnFiles() throws {
    let store = tempStore()
    let dir = store.url.deletingLastPathComponent()
    try store.save(Snapshot())
    let sibling = dir.appendingPathComponent("usage_meter.json")
    try Data("{}".utf8).write(to: sibling)
    try Data("{broken".utf8).write(to: dir.appendingPathComponent("snapshot-unreadable-1.json"))
    try store.erase()
    #expect(!FileManager.default.fileExists(atPath: store.url.path))
    #expect(!FileManager.default.fileExists(atPath: dir.appendingPathComponent("snapshot-unreadable-1.json").path))
    #expect(FileManager.default.fileExists(atPath: sibling.path), "a file the app keeps beside the snapshot survives")
    try store.erase()  // erasing nothing is fine
}

/// A snapshot written by the code before the agent (two-path kit, 673442f): everything in it still loads.
@Test func aSnapshotFromBeforeTheAgentStillLoads() throws {
    let data = try Data(contentsOf: fixtures.appendingPathComponent("snapshot_pre_agent.json"))
    let snap = try JSONDecoder.offload.decode(Snapshot.self, from: data)
    #expect(snap.state.things.map(\.title) == ["Çamaşırları as", "Rapor"])
    #expect(snap.state.things[0].state == .done && snap.state.things[1].work?.total == 4)
    #expect(snap.state.appliedUtterances == ["held-1"])
    #expect(snap.queue.waiting.map(\.text) == ["yarın fatura"])
    #expect(snap.usage.calls == 1 && snap.usage.totalCostUSD > 0)
    #expect(snap.trace?.records.count == 2 && snap.trace?.records[0].text == "çamaşırları asmam lazım")
    #expect(snap.line == .failure(.offline))
    // Written back and read again, nothing is lost; and a Session built on it keeps the meter and the trace.
    let again = try JSONDecoder.offload.decode(Snapshot.self, from: try JSONEncoder.offload.encode(snap))
    #expect(again == snap)
    let s = Session(snap)
    #expect(s.usage == snap.usage && s.trace == snap.trace && s.queue == snap.queue && s.state == snap.state)
}

/// The meter and the trace can live in a file of their own and be handed to any Session.
@Test func usageAndTraceCanBeInjected() {
    var usage = UsageLog()
    usage.record(Usage(input: 10, output: 5), at: date("2026-11-28", "12:00"))
    var trace = TraceLog(salt: "kept")
    trace.begin("held-9", words: "x", at: date("2026-11-28", "12:00"), versions: ["v"])
    let s = Session(Snapshot(), usage: usage, trace: trace)
    #expect(s.usage == usage && s.trace == trace)
    #expect(Session(Snapshot()).usage.calls == 0)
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

// MARK: - A stored file from another build: only the state must decode; every part around it falls back to its default.

/// A full snapshot (things, held words, set-aside words, usage, trace, line) as JSON, changed by `change`.
private func storedFile(_ change: (inout [String: JSONValue]) -> Void) throws -> (Snapshot, Data) {
    var queue = OfflineQueue()
    queue.hold("yarın bankaya", at: date("2026-11-28", "12:40"))
    queue.hold("şunu yap", at: date("2026-11-28", "12:41"))
    queue.setAside(2)
    var usage = UsageLog()
    usage.record(Usage(input: 1000, output: 100), at: date("2026-11-28", "12:41"))
    var trace = TraceLog(salt: "s")
    trace.begin("held-1", words: "x", at: date("2026-11-28", "12:40"), versions: ["v"])
    let snap = Snapshot(state: try sampleState(), queue: queue, usage: usage, line: .failure(.offline),
                        lastOpened: date("2026-11-28", "12:00"), trace: trace)
    guard case .object(var o)? = JSONValue.parse(try JSONEncoder.offload.encode(snap)) else { throw CocoaError(.coderInvalidValue) }
    change(&o)
    return (snap, Agent.encode(.object(o)))
}

private func object(_ v: JSONValue?) -> [String: JSONValue] { if case .object(let o)? = v { return o } else { return [:] } }

@Test func anUnknownExtraFieldChangesNothing() throws {
    let (snap, data) = try storedFile { o in
        o["somethingNew"] = .object(["a": .number(1)])
        var q = object(o["queue"]); q["later"] = .string("x"); o["queue"] = .object(q)
        var u = object(o["usage"]); u["currency"] = .string("USD"); o["usage"] = .object(u)
    }
    #expect(try JSONDecoder.offload.decode(Snapshot.self, from: data) == snap)
}

@Test func aMissingNonStateFieldFallsBackAndTheThingsAndWordsSurvive() throws {
    let (snap, data) = try storedFile { o in
        o["usage"] = nil
        var q = object(o["queue"])
        q["nextID"] = nil
        if case .array(let items)? = q["waiting"] {
            q["waiting"] = .array(items.map { var i = object($0); i["attempts"] = nil; return .object(i) } + [.object(["id": .number(9)])])
        }
        o["queue"] = .object(q)
    }
    let store = tempStore()
    try FileManager.default.createDirectory(at: store.url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try data.write(to: store.url)
    guard case .loaded(var back) = store.load() else { Issue.record("not loaded: the whole file was given up"); return }
    #expect(back.state == snap.state && back.line == snap.line && back.trace == snap.trace && back.lastOpened == snap.lastOpened)
    #expect(back.queue.waiting.map(\.text) == ["yarın bankaya"] && back.queue.setAside.map(\.text) == ["şunu yap"])
    #expect(back.usage == UsageLog())
    #expect(back.queue.hold("yeni", at: date("2026-11-28", "13:00")).id == 3, "ids go on after the ones that were read")
}

@Test func aMalformedTraceLineOrQueueFallsBackAndTheThingsSurvive() throws {
    let (snap, data) = try storedFile { o in
        o["trace"] = .object(["records": .string("oops")])
        o["line"] = .number(42)
        o["lastOpened"] = .string("yesterday")
        o["shownOffers"] = .number(1)
    }
    let back = try JSONDecoder.offload.decode(Snapshot.self, from: data)
    #expect(back.state == snap.state && back.queue == snap.queue && back.usage == snap.usage)
    #expect(back.trace == nil && back.line == nil && back.lastOpened == nil && back.shownOffers == nil)

    // A queue that cannot be read at all: the things survive, and a new utterance never takes an id already applied.
    var applied = try sampleState()
    applied = Reducer.reduce(applied, [Op(.add(NewThing(title: "Süt al")))], now: saturday, utterance: "held-7").state
    var raw = object(JSONValue.parse(try JSONEncoder.offload.encode(Snapshot(state: applied))))
    raw["queue"] = .string("gone")
    var lost = try JSONDecoder.offload.decode(Snapshot.self, from: Agent.encode(.object(raw)))
    #expect(lost.state == applied && lost.queue.isEmpty)
    #expect(lost.queue.hold("yeni", at: date("2026-11-28", "13:00")).id == 8)
    // The state itself is the one part that must decode.
    raw["state"] = .string("gone")
    #expect(throws: (any Error).self) { try JSONDecoder.offload.decode(Snapshot.self, from: Agent.encode(.object(raw))) }
}

/// A file that is there but cannot be read (protected data while the phone is locked) is not "no file":
/// here a directory stands in for it, which cannot be read as a file either.
@Test func aFileThatExistsButCannotBeReadIsNotEmpty() throws {
    let store = tempStore()
    try FileManager.default.createDirectory(at: store.url, withIntermediateDirectories: true)
    guard case .notYetReadable = store.load() else { Issue.record("expected notYetReadable"); return }
    #expect(FileManager.default.fileExists(atPath: store.url.path), "nothing was moved aside")
}

@Test func nothingIsSavedOverAFileThatCannotBeRead() throws {
    let store = tempStore()
    try FileManager.default.createDirectory(at: store.url, withIntermediateDirectories: true)
    #expect(throws: SnapshotStore.ExistingFileNotReadable.self) { try store.save(Snapshot()) }
    var isDir: ObjCBool = false
    #expect(FileManager.default.fileExists(atPath: store.url.path, isDirectory: &isDir) && isDir.boolValue, "still what it was")
    // A readable file, and no file, are saved over as before.
    let other = tempStore()
    try other.save(Snapshot())
    try other.save(Snapshot(lastOpened: date("2026-11-28", "12:40")))
    guard case .loaded(let back) = other.load() else { Issue.record("not loaded"); return }
    #expect(back.lastOpened == date("2026-11-28", "12:40"))
}

/// A file from before reminders loads with every thing on the default; a reminder choice survives the store.
@Test func aReminderChoiceIsStoredAndAnOlderFileLoadsWithout() throws {
    let old = try JSONDecoder.offload.decode(Snapshot.self, from: try Data(contentsOf: fixtures.appendingPathComponent("snapshot_pre_agent.json")))
    #expect(!old.state.things.isEmpty && old.state.things.allSatisfy { $0.remindMinutes == nil })
    var state = try sampleState()
    state.things[1].remindMinutes = 15
    state.things[2].remindMinutes = -1
    let store = tempStore()
    try store.save(Snapshot(state: state))
    guard case .loaded(let back) = store.load() else { Issue.record("not loaded"); return }
    #expect(back.state == state && back.state.things.map(\.remindMinutes) == [nil, 15, -1, nil, nil, nil])
    try store.erase()
}
