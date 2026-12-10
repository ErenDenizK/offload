import Foundation
import OffloadCore

/// Speed ladder rung e: keeping the prompt cache warm. The cached prefix (tools and system prompt) lives
/// five minutes from the start of the last request that wrote or read it (claude-api reference,
/// prompt-caching.md "Choosing the TTL", read 2026-12-10). After a longer pause his first request writes
/// it again; a warm-up sent when the mic opens does that writing while he is still speaking.

/// How one `Agent.warm` call ended. For the developer log's counts only: nothing here is ever shown.
public enum Warmed: Hashable, Sendable {
    /// Nothing was sent: the flag is off, there is no key, or the prefix was sent recently enough.
    case skipped
    /// The warm-up went through; its usage is billed like any request's (`Session.Event.warmed`).
    case sent(Usage)
    /// It did not go through. Nothing is retried: his real request simply finds the cache as it is.
    case failed(InterpretFailure)
}

/// When each cached prefix was last sent from this process, by a warm-up or by a real request.
public final class CacheWarmth: @unchecked Sendable {
    public static let shared = CacheWarmth()
    private let lock = NSLock()
    private var last: [Int: Date] = [:]

    public init() {}

    /// True when the prefix is due (not sent within `interval` before `date`), and it then counts as sent
    /// at `date`: taken before the request leaves, so two calls at once send one warm-up, and kept when it
    /// fails, so a failing warm-up is not repeated with every tap on the mic.
    func claim(_ prefix: Int, at date: Date, interval: TimeInterval) -> Bool {
        lock.withLock {
            // A clock set back (a negative gap) counts as due: better one warm-up too many than none for hours.
            if let t = last[prefix], (0..<interval).contains(date.timeIntervalSince(t)) { return false }
            last[prefix] = date
            return true
        }
    }

    func touch(_ prefix: Int, at date: Date) {
        lock.withLock { if last[prefix].map({ $0 < date }) ?? true { last[prefix] = date } }
    }
}

extension Agent {
    /// At most one warm-up per prefix in this long. Four minutes, a minute under the cache's five: a prefix
    /// sent less than four minutes before the mic opened is still cached when his words arrive up to a
    /// minute later, so warming it again would buy nothing; an older one may run out while he speaks.
    public static let warmInterval: TimeInterval = 240
    /// A warm-up that has not answered by now is of no use to the turn it was for.
    static let warmTimeout: TimeInterval = 15

    /// What decides the cached bytes and whose cache it is: the connection and credential, the model, and
    /// every setting that changes tools, system text or how thinking is rendered. In memory only; the
    /// credential enters as a per-process hash.
    static func prefix(_ config: AgentConfig, key: String) -> Int {
        var h = Hasher()
        h.combine(base(config)); h.combine(key)
        h.combine(config.models.agent.id); h.combine(config.models.agent.effort); h.combine(config.models.agent.thinking)
        h.combine(config.language); h.combine(config.reminders); h.combine(config.memory); h.combine(config.relations)
        return h.finalize()
    }

    /// Call when he starts listening (the mic opens). With `AgentConfig.warmCache` on, and unless this
    /// prefix was sent in the last `warmInterval`, sends `warmBody` over the agent's connection, so the
    /// request that carries his words reads the tools and system prompt from the cache. It touches no
    /// Session and no conversation, shows nothing, and a failure is only reported back for the log.
    /// `key` is the connection's credential, as for `turn`.
    @discardableResult
    public func warm(key: String?, at date: Date = Date()) async -> Warmed {
        guard config.warmCache, let key, !key.isEmpty,
              warmth.claim(Self.prefix(config, key: key), at: date, interval: Self.warmInterval) else { return .skipped }
        let request = HTTPRequest(url: Self.base(config).appendingPathComponent("v1/messages"), method: "POST",
                                  headers: Self.headers(key: key, config: config), body: Self.encode(Self.warmBody(config: config)),
                                  timeout: Self.warmTimeout)
        do {
            let r = try await transport.send(request)
            guard (200..<300).contains(r.status) else { return .failed(Self.failure(status: r.status, headers: r.headers, body: r.body)) }
            guard case .object(let root)? = JSONValue.parse(r.body), let u = Usage.from(root["usage"]) else { return .failed(.malformed("warm: no usage")) }
            return .sent(u)
        } catch {
            return .failed(Self.map(error))
        }
    }
}
