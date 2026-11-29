import Foundation
import OffloadCore

/// One utterance, as the system handled it: route, what came back (kinds and counts, not content),
/// what the validator refused, how the dates went, what happened to a proposal, an undo soon after,
/// and every call's latency and tokens. Stored only on the device, never sent anywhere.
public struct TraceRecord: Hashable, Codable, Sendable {
    public struct Call: Hashable, Codable, Sendable {
        /// "fast" or "assistant".
        public var path: String
        public var latencyMs: Int
        public var usage: Usage
        public var costUSD: Double
    }

    public struct Dates: Hashable, Codable, Sendable {
        /// The phrase resolved by the table.
        public var resolved = 0
        /// More than one reading: asked.
        public var ambiguous = 0
        /// In no table and no plausible value: asked.
        public var unknown = 0
        /// In no table: the model's value was used.
        public var modelFallback = 0
        /// The table's reading and the model's own value differed (the table won).
        public var disagreed = 0
    }

    public var at: Date
    public var utterance: String
    public var promptVersions: [String]
    /// "tr", "en" or "mixed".
    public var language: String
    public var textLength: Int
    /// Salted hash of the words; the words themselves only with the owner's debug switch on.
    public var textHash: String
    public var text: String?
    public var route: String?
    public var why: String?
    /// Op kind → count (add 2, close 1, say 1).
    public var ops: [String: Int] = [:]
    /// Reason codes of refused ops (decoder and validator), e.g. "unknownID", "dayInPast".
    public var rejections: [String] = []
    public var dates = Dates()
    /// "shown", "accepted" or "declined".
    public var proposal: String?
    /// Seconds from placing to an undo (the wrong-intent signal); nil when not undone soon.
    public var undoneAfter: Double?
    public var calls: [Call] = []
    /// A failure state, e.g. "offline", "refusal", "malformed".
    public var error: String?
}

/// The trace: append-only, capped (a ring: the oldest records go first).
public struct TraceLog: Hashable, Codable, Sendable {
    public static let maxRecords = 500
    public static let maxBytes = 512 * 1024
    /// Undos later than this are not counted as "wrong intent".
    public static let undoWindow: TimeInterval = 120

    public private(set) var records: [TraceRecord] = []
    /// Per install; the hash cannot be matched against words from elsewhere.
    public var salt: String
    /// The owner's debug switch: keep the words too (still only on the device). Off by default.
    public var storesText = false

    public init(salt: String = UUID().uuidString, storesText: Bool = false) {
        self.salt = salt
        self.storesText = storesText
    }

    /// Starts a record for an utterance (or returns the index of the existing one).
    @discardableResult
    public mutating func begin(_ utterance: String, words: String, at date: Date, versions: [String]) -> Int {
        if let i = records.lastIndex(where: { $0.utterance == utterance }) { return i }
        records.append(TraceRecord(at: date, utterance: utterance, promptVersions: versions, language: Self.language(words),
                                   textLength: words.count, textHash: Self.hash(words, salt: salt), text: storesText ? words : nil))
        trim()
        return records.count - 1
    }

    public mutating func update(_ utterance: String, _ change: (inout TraceRecord) -> Void) {
        guard let i = records.lastIndex(where: { $0.utterance == utterance }) else { return }
        change(&records[i])
    }

    mutating func trim() {
        if records.count > Self.maxRecords { records.removeFirst(records.count - Self.maxRecords) }
        let e = JSONEncoder()
        while records.count > 1, ((try? e.encode(records))?.count ?? 0) > Self.maxBytes { records.removeFirst() }
    }

    /// FNV-1a over salt and words, hex. Not reversible without the words, and different on every device.
    public static func hash(_ words: String, salt: String) -> String {
        var h: UInt64 = 0xcbf2_9ce4_8422_2325
        for b in Array((salt + "\u{1F}" + words).utf8) { h = (h ^ UInt64(b)) &* 0x100_0000_01b3 }
        return String(h, radix: 16)
    }

    /// Words from the English date table, and common English words, decide "en" or "mixed".
    static let englishWords: Set<String> = ["the", "and", "to", "a", "an", "is", "my", "i", "by", "at", "on", "for", "with",
                                            "meeting", "deadline", "report", "tomorrow", "today", "next", "week", "pm", "am",
                                            "monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"]
    static let turkishLetters: Set<Character> = ["ç", "ğ", "ı", "ö", "ş", "ü", "Ç", "Ğ", "İ", "Ö", "Ş", "Ü"]
    static let turkishWords: Set<String> = ["ve", "bir", "de", "da", "ya", "bu", "şey", "lazım", "var", "yarın", "bugün", "mi", "ne"]

    public static func language(_ words: String) -> String {
        let tokens = words.lowercased().split { !$0.isLetter && $0 != "'" }.map { String($0.split(separator: "'").first ?? "") }
        let tr = words.contains { turkishLetters.contains($0) } || tokens.contains { turkishWords.contains($0) }
        let en = tokens.contains { englishWords.contains($0) }
        switch (tr, en) {
        case (true, true): return "mixed"
        case (false, true): return "en"
        default: return "tr"
        }
    }

    /// The date outcomes of a batch: each op's spoken words read again by the same resolver.
    static func dates(_ ops: [Op], questions: [DateQuestion], now: Now, resolver: any DateResolver) -> TraceRecord.Dates {
        var d = TraceRecord.Dates()
        d.ambiguous = questions.filter { !$0.candidates.isEmpty }.count
        d.unknown = questions.filter { $0.candidates.isEmpty }.count
        for op in ops {
            for (field, words) in op.said {
                guard let r = resolver.resolve(words, now: now), !r.isRepeating else {
                    if !questions.contains(where: { $0.phrase == words }) { d.modelFallback += 1 }
                    continue
                }
                guard r.candidates.count == 1 || r.isUndated else { continue }
                d.resolved += 1
                if let m = r.candidates.first, let given = modelDay(op.action, field), given != m.day { d.disagreed += 1 }
            }
        }
        return d
    }

    static func modelDay(_ a: Action, _ f: DateField) -> Day? {
        switch (a, f) {
        case (.add(let n), .when): return n.when.day
        case (.add(let n), .deadline): return n.deadline?.day
        case (.move(_, let w), .when): return w.day
        case (.edit(_, let p), .deadline): if case .set(let d) = p.deadline { return d.day } else { return nil }
        default: return nil
        }
    }

    /// The case name of an error, without its payload ("unknownID").
    static func code(_ e: Any) -> String { String(String(describing: e).prefix { $0 != "(" }) }
}

/// A small report from the trace, for a Settings screen or an export (pure; counts and rates only).
public struct TraceReport: Hashable, Codable, Sendable {
    public struct DayRow: Hashable, Codable, Sendable {
        public var day: String
        public var utterances: Int
        public var toAssistant: Int
        public var withRejections: Int
        public var undoneSoon: Int
        public var costUSD: Double
    }

    public var utterances: Int
    public var days: [DayRow]
    /// Share of utterances routed to the assistant.
    public var assistantShare: Double
    /// Share of utterances with at least one refused op.
    public var rejectionRate: Double
    public var topRejections: [String: Int]
    /// Share of placed utterances undone within the window (the wrong-intent signal).
    public var undoRate: Double
    public var proposals: [String: Int]
    public var dates: TraceRecord.Dates
    public var errors: [String: Int]
    public var latencyP50Ms: Int
    public var latencyP95Ms: Int
    public var tokens: Usage
    public var costUSD: Double
    public var promptVersions: [String]

    public static func make(_ records: [TraceRecord], calendar: Calendar = .offload, topN: Int = 5) -> TraceReport {
        let n = records.count
        func share(_ k: Int) -> Double { n == 0 ? 0 : Double(k) / Double(n) }
        let byDay = Dictionary(grouping: records) { Now($0.at, calendar: calendar).day.iso }
        let days = byDay.keys.sorted().map { d -> DayRow in
            let rs = byDay[d]!
            return DayRow(day: d, utterances: rs.count, toAssistant: rs.filter { $0.route == "assistant" }.count,
                          withRejections: rs.filter { !$0.rejections.isEmpty }.count,
                          undoneSoon: rs.filter { $0.undoneAfter != nil }.count,
                          costUSD: rs.flatMap(\.calls).reduce(0) { $0 + $1.costUSD })
        }
        var reasons: [String: Int] = [:]
        for r in records { for c in r.rejections { reasons[c, default: 0] += 1 } }
        let top = Dictionary(uniqueKeysWithValues: reasons.sorted { ($0.value, $1.key) > ($1.value, $0.key) }.prefix(topN).map { ($0.key, $0.value) })
        var proposals: [String: Int] = [:], errors: [String: Int] = [:]
        var dates = TraceRecord.Dates(), tokens = Usage()
        for r in records {
            if let p = r.proposal { proposals[p, default: 0] += 1 }
            if let e = r.error { errors[e, default: 0] += 1 }
            dates.resolved += r.dates.resolved; dates.ambiguous += r.dates.ambiguous; dates.unknown += r.dates.unknown
            dates.modelFallback += r.dates.modelFallback; dates.disagreed += r.dates.disagreed
            for c in r.calls {
                tokens.input += c.usage.input; tokens.output += c.usage.output
                tokens.cacheRead += c.usage.cacheRead; tokens.cacheWrite += c.usage.cacheWrite
            }
        }
        let placed = records.filter { $0.route == "place" && $0.error == nil }.count
        let latencies = records.flatMap(\.calls).map(\.latencyMs).sorted()
        return TraceReport(utterances: n, days: days, assistantShare: share(records.filter { $0.route == "assistant" }.count),
                           rejectionRate: share(records.filter { !$0.rejections.isEmpty }.count), topRejections: top,
                           undoRate: placed == 0 ? 0 : Double(records.filter { $0.undoneAfter != nil }.count) / Double(placed),
                           proposals: proposals, dates: dates, errors: errors,
                           latencyP50Ms: percentile(latencies, 0.5), latencyP95Ms: percentile(latencies, 0.95),
                           tokens: tokens, costUSD: records.flatMap(\.calls).reduce(0) { $0 + $1.costUSD },
                           promptVersions: Array(Set(records.flatMap(\.promptVersions))).sorted())
    }

    /// Nearest-rank percentile of sorted values (0 when empty).
    public static func percentile(_ sorted: [Int], _ p: Double) -> Int {
        guard !sorted.isEmpty else { return 0 }
        let rank = Int((p * Double(sorted.count)).rounded(.up))
        return sorted[min(sorted.count - 1, max(0, rank - 1))]
    }

    /// The export the owner can save: sorted keys, readable.
    public var json: Data {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys, .prettyPrinted]
        return (try? e.encode(self)) ?? Data()
    }
}
