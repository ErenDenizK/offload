import Foundation
import OffloadCore

/// Token counts from the `usage` object of one response.
public struct Usage: Hashable, Codable, Sendable {
    public var input: Int
    public var output: Int
    public var cacheWrite: Int
    public var cacheRead: Int

    public init(input: Int = 0, output: Int = 0, cacheWrite: Int = 0, cacheRead: Int = 0) {
        self.input = input
        self.output = output
        self.cacheWrite = cacheWrite
        self.cacheRead = cacheRead
    }

    static func from(_ v: JSONValue?) -> Usage? {
        guard case .object(let o)? = v else { return nil }
        func int(_ k: String) -> Int {
            if case .number(let n)? = o[k], n.isFinite { return Int(n) }
            return 0
        }
        return Usage(input: int("input_tokens"), output: int("output_tokens"),
                     cacheWrite: int("cache_creation_input_tokens"), cacheRead: int("cache_read_input_tokens"))
    }
}

/// Prices in USD per million tokens. Defaults: Claude Haiku 5.5 for prompts up to 100K tokens
/// (platform.claude.com/docs/en/about-claude/pricing, read 2026-11-29): input 0.10, output 0.50,
/// cache read 0.1x input, 5-minute cache write 1.25x input.
public struct Pricing: Hashable, Sendable {
    public var input: Double
    public var output: Double
    public var cacheWrite: Double
    public var cacheRead: Double

    public init(input: Double, output: Double, cacheWrite: Double, cacheRead: Double) {
        self.input = input
        self.output = output
        self.cacheWrite = cacheWrite
        self.cacheRead = cacheRead
    }

    public static let haiku = Pricing(input: 0.10, output: 0.50, cacheWrite: 0.125, cacheRead: 0.01)
    /// Claude Sonnet 5.5, same page: input 2.00, output 10.00, 5-minute cache write 2.50, cache read 0.10.
    public static let sonnet = Pricing(input: 2.00, output: 10.00, cacheWrite: 2.50, cacheRead: 0.10)

    /// An estimate: the prompt length tier and any later price change are not modelled.
    public func cost(_ u: Usage) -> Double {
        (Double(u.input) * input + Double(u.output) * output + Double(u.cacheWrite) * cacheWrite + Double(u.cacheRead) * cacheRead) / 1_000_000
    }
}

/// One line per call: what it used and what that cost, never the words.
public struct UsageEntry: Hashable, Codable, Sendable {
    public var at: Date
    public var usage: Usage
    public var costUSD: Double
}

public struct UsageLog: Hashable, Codable, Sendable {
    /// The latest entries, at most `limit`.
    public private(set) var entries: [UsageEntry] = []
    /// Totals over every call ever logged, kept when old entries roll off.
    public private(set) var calls: Int = 0
    public private(set) var totalCostUSD: Double = 0
    public private(set) var total = Usage()
    static let limit = 500

    public init() {}

    public mutating func record(_ usage: Usage, at: Date, pricing: Pricing = .haiku) {
        let cost = pricing.cost(usage)
        entries.append(UsageEntry(at: at, usage: usage, costUSD: cost))
        if entries.count > Self.limit { entries.removeFirst(entries.count - Self.limit) }
        calls += 1
        totalCostUSD += cost
        total.input += usage.input
        total.output += usage.output
        total.cacheWrite += usage.cacheWrite
        total.cacheRead += usage.cacheRead
    }
}
