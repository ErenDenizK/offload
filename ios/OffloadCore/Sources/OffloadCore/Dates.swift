import Foundation

/// One possible reading of a spoken time.
public struct Moment: Hashable, Comparable, Sendable, CustomStringConvertible {
    public var day: Day
    public var time: ClockTime?
    public var part: PartOfDay?

    public init(_ day: Day, time: ClockTime? = nil, part: PartOfDay? = nil) {
        self.day = day
        self.time = time
        self.part = part
    }

    public static func < (a: Moment, b: Moment) -> Bool {
        (a.day, a.time?.minutes ?? -1) < (b.day, b.time?.minutes ?? -1)
    }

    public var description: String {
        [day.iso, time?.hhmm, part?.rawValue].compactMap { $0 }.joined(separator: " ")
    }
}

/// The result of reading the time words in a phrase. More than one candidate means the words
/// are ambiguous; the caller asks instead of guessing.
public struct DateReading: Hashable, Sendable {
    /// "...'e kadar", "by", "deadline": the moment is a deadline, not a day to do it.
    public var isDeadline: Bool
    /// "bir ara", "someday": said to have no date.
    public var isUndated: Bool
    /// "haftaya", "next week": the one candidate is the Monday of that week.
    public var isWeek: Bool = false
    /// "her salı", "every Tuesday": a repetition. The candidates are only the next occurrence.
    public var isRepeating: Bool = false
    public var candidates: [Moment]
    /// The end of a spoken range ("13'ten 15'e kadar", "from 2 to 4"); the candidates hold its start.
    /// Set only when the start is one clock time. It may fall after midnight (22:00 to 01:00).
    public var end: ClockTime? = nil
    public var isAmbiguous: Bool { candidates.count > 1 }
}

public enum DateLanguage: String, CaseIterable, Codable, Sendable {
    case turkish = "tr", english = "en", mixed
}

/// Reads date and time words in one language against an injected `Now`. The model never does
/// calendar math; it may only copy from `promptTable`.
public protocol DateResolver: Sendable {
    var language: DateLanguage { get }
    func resolve(_ text: String, now: Now) -> DateReading?
    func promptTable(now: Now, days: Int) -> [String]
    /// The words of `said` that he did not say in `heard` (empty when every word is his).
    func unheard(_ said: String, in heard: [String]) -> [String]
    /// Whether `text` holds any date or time word at all (a day, a weekday, a month, a number, a part of
    /// day, a unit, a deadline word). False means the words cannot carry a day, a time or a deadline.
    func holdsDateWord(_ text: String) -> Bool
}

public extension DateResolver {
    /// A resolver that cannot tell keeps every date it is given.
    func holdsDateWord(_ text: String) -> Bool { true }
}

/// The one resolver: generic code over a language's `DateWords` table.
public struct TableDateResolver: DateResolver {
    public let language: DateLanguage
    let words: DateWords

    public init(_ language: DateLanguage) {
        self.language = language
        switch language {
        case .turkish: words = .turkish
        case .english: words = .english
        case .mixed: words = .mixed
        }
    }

    public func resolve(_ text: String, now: Now) -> DateReading? {
        var r = Reader(tokens: Self.tokenize(text), now: now, w: words)
        return r.read()
    }

    public func promptTable(now: Now, days: Int = 14) -> [String] {
        (0..<max(0, days)).map { i in
            let d = now.day.adding(days: i)
            let label = i < words.labels.count ? " (\(words.labels[i]))" : ""
            return "\(d.iso) \(words.weekdayNames[d.weekday.index]) \(d.day) \(words.monthNames[d.month - 1])\(label)"
        }
    }

    /// Lowercase (Turkish I/İ kept apart), Turkish letters to ASCII, apostrophes unified.
    static func fold(_ s: String) -> String {
        let lowered = s.replacingOccurrences(of: "İ", with: "i").replacingOccurrences(of: "I", with: "ı").lowercased()
        let map: [Character: Character] = ["ç": "c", "ğ": "g", "ı": "i", "ö": "o", "ş": "s", "ü": "u", "â": "a", "î": "i", "û": "u", "’": "'", "‘": "'"]
        return String(lowered.map { map[$0] ?? $0 })
    }

    static func tokenize(_ text: String) -> [String] {
        let cleaned = fold(text).map { c -> Character in ",;!?\"()[]{}".contains(c) ? " " : c }
        return String(cleaned).split(whereSeparator: \.isWhitespace).map { t in
            var s = String(t)
            while s.hasSuffix(".") { s.removeLast() }
            return s
        }.filter { !$0.isEmpty }.flatMap(splitRange)
    }

    /// "13-15" and "13:00-15:30" as three tokens, the dash between them a range link; an ISO day stays whole.
    static func splitRange(_ s: String) -> [String] {
        guard Day(iso: s) == nil, let h = s.firstIndex(of: "-"), h != s.startIndex, s[s.index(before: h)].isNumber,
              s.index(after: h) < s.endIndex, s[s.index(after: h)].isNumber else { return [s] }
        return [String(s[..<h]), "-", String(s[s.index(after: h)...])]
    }
}

// MARK: - His words

extension TableDateResolver {
    /// Case endings dictation and typing split off with an apostrophe or a space ("11'de", "11 de").
    static let endings: Set<String> = ["a", "e", "ya", "ye", "da", "de", "ta", "te", "dan", "den", "tan", "ten", "na", "ne", "nda", "nde",
                                       "i", "u", "yi", "yu", "in", "un", "nin", "nun"]

    /// A said field is made of his words: each word of `said` must occur in `heard` (his messages),
    /// after folding case and Turkish letters, apostrophes and split endings, a stem with its suffix
    /// ("yarına", "yarın"), and the same table meaning ("11" and "on bir", "yarın" and "tomorrow").
    /// Two words with different table meanings never match by spelling ("pazar", "pazartesi").
    public func unheard(_ said: String, in heard: [String]) -> [String] {
        func pieces(_ s: String) -> [String] { s.split { !$0.isLetter && !$0.isNumber }.map(String.init) }
        let his = heard.flatMap(pieces).map(Self.fold)
        var meanings = Set(his.compactMap(meaning))
        for (a, b) in zip(his, his.dropFirst()) { if let n = composite(a, b) { meanings.insert("n:\(n)") } }
        let words = pieces(said)
        let folded = words.map(Self.fold)
        var ok = folded.map { p in
            let m = meaning(p)
            if let m, meanings.contains(m) { return true }
            if Self.endings.contains(p), his.contains(where: { $0.hasSuffix(p) }) { return true }
            return his.contains { h in
                if p == h { return true }
                if let m, let n = meaning(h), m != n { return false }
                return Self.stem(p, h)
            }
        }
        for i in folded.indices.dropLast() {
            if let n = composite(folded[i], folded[i + 1]), meanings.contains("n:\(n)") { ok[i] = true; ok[i + 1] = true }
        }
        return zip(words, ok).filter { !$0.1 }.map(\.0)
    }

    /// Generous on purpose: a word the reader knows in any role counts (a number, "kadar"; "bu" excepted),
    /// and so does a longer form of a day, weekday, month or part-of-day word ("sabahleyin", "akşamüstü").
    /// Only words with nothing of the tables in them are dateless ("ya şey, çamaşırları asmam lazım").
    public func holdsDateWord(_ text: String) -> Bool {
        if resolve(text, now: Now(day: Day(year: 2026, month: 1, day: 1)!, time: ClockTime(hour: 12, minute: 0)!)) != nil { return true }
        let stems = (words.dayOffsets.map(\.0) + words.weekdays.map(\.0) + words.months.map(\.0) + words.parts.map(\.0))
            .map(\.stem).filter { $0.count >= 4 }
        let markers = words.deadlineWords + words.halfWords + words.dayOfMonthMarkers + words.meridiem.map(\.0)
        return Self.tokenize(text).contains { t in
            if t.first?.isNumber == true { return true }
            if let m = meaning(t), m != "x:this" { return true }
            if stems.contains(where: t.hasPrefix) { return true }
            return markers.contains { rest(t, $0) != nil }
        }
    }

    /// The same word with another suffix: one a prefix of the other, a shared stem of four letters,
    /// or a stem whose last consonant softens before a suffix ("buçuk", "buçuğa"); or two words written
    /// as one ("haftasonu").
    static func stem(_ a: String, _ b: String) -> Bool {
        let (short, long) = a.count <= b.count ? (a, b) : (b, a)
        guard short.count >= 3 else { return false }
        if long.hasPrefix(short) || short.count >= 4 && long.contains(short) { return true }
        let shared = zip(short, long).prefix { $0 == $1 }.count
        if shared >= 4 { return true }
        return short.count >= 4 && "kptc".contains(short.last!) && long.hasPrefix(short.dropLast())
    }

    /// What a folded word means in the table ("o:1" tomorrow, "w:tue", "p:evening", "n:11", "u:7" a week), if anything.
    func meaning(_ t: String) -> String? {
        let digits = t.prefix { $0.isASCII && $0.isNumber }
        if !digits.isEmpty { return Int(digits).map { "n:\($0)" } }
        func hit(_ w: DateWords.W) -> Bool { rest(t, w) != nil }
        if let o = words.dayOffsets.first(where: { hit($0.0) }) { return "o:\(o.1)" }
        if let d = words.weekdays.first(where: { hit($0.0) }) { return "w:\(d.1)" }
        if let m = words.months.first(where: { hit($0.0) }) { return "m:\(m.1)" }
        if words.nextMarkers.contains(where: { hit($0.0) }) { return "x:next" }
        if words.comingMarkers.contains(where: hit) { return "x:coming" }
        if words.thisMarkers.contains(where: hit) { return "x:this" }
        if words.weekendWords.contains(where: hit) { return "x:weekend" }
        // A unit of time before "week" as a marker: "hafta", "week" and "weeks" are one meaning.
        if let u = words.units.first(where: { hit($0.0) }) { return "u:\(u.days)" }
        if let u = words.otherUnits.first(where: { hit($0.0) }) { return "u:\(u.1)" }
        if words.weekWords.contains(where: hit) { return "x:week" }
        if let p = words.parts.first(where: { hit($0.0) }) { return "p:\(p.1)" }
        if let n = words.numbers.first(where: { t.hasPrefix($0.0.stem) && t.count - $0.0.stem.count <= 3 }) { return "n:\(n.1)" }
        return nil
    }

    /// "on bir", "twenty one": tens and a unit, as the reader adds them.
    func composite(_ a: String, _ b: String) -> Int? {
        guard a.first?.isNumber == false, let x = meaning(a), let y = meaning(b), x.hasPrefix("n:"), y.hasPrefix("n:"),
              let tens = Int(x.dropFirst(2)), let unit = Int(y.dropFirst(2)), [10, 20, 30].contains(tens), (1...9).contains(unit) else { return nil }
        return tens + unit
    }
}

/// Kept for callers that only speak Turkish.
public enum TurkishDates {
    public static func resolve(_ text: String, now: Now) -> DateReading? { TableDateResolver(.turkish).resolve(text, now: now) }
    public static func promptTable(now: Now, days: Int = 14) -> [String] { TableDateResolver(.turkish).promptTable(now: now, days: days) }
}

// MARK: - The reader

private typealias W = DateWords.W

/// The suffix left after a word, if the token is that word ("salıya" → "ya"); nil if not.
private func rest(_ token: String, _ w: W) -> String? {
    let base = token.split(separator: "'", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? token
    let full = token.replacingOccurrences(of: "'", with: "")
    if base == w.stem { return String(full.dropFirst(w.stem.count)) }
    if full.hasPrefix(w.stem), full.count - w.stem.count <= w.suffix { return String(full.dropFirst(w.stem.count)) }
    return nil
}

private func first<T>(_ token: String?, _ table: [(W, T)]) -> T? {
    guard let token else { return nil }
    return table.first { rest(token, $0.0) != nil }?.1
}

private func any(_ token: String?, _ table: [W]) -> Bool {
    guard let token else { return false }
    return table.contains { rest(token, $0) != nil }
}

private struct Reader {
    let tokens: [String]
    let now: Now
    let w: DateWords
    var i = 0
    var days: [Day]?
    var weekend = false
    var week = false
    var part: PartOfDay?
    var exact: ClockTime?
    var hour: Int?
    var minute = 0
    var pm: Bool?
    var deadline = false
    var undated = false
    var repeating = false
    // A spoken range. Once it is open, a later hour and part of day are its end, never the start.
    var range = false
    var rangeStart = false
    var linkEnd: Int?
    var hourEnd: Int?
    var endHour: (h: Int, minute: Int, pm: Bool?)?
    var endExact: ClockTime?
    var endPart: PartOfDay?

    init(tokens: [String], now: Now, w: DateWords) {
        self.tokens = tokens
        self.now = now
        self.w = w
    }

    var today: Day { now.day }
    func at(_ k: Int) -> String? { k >= 0 && k < tokens.count ? tokens[k] : nil }

    /// Matches a phrase starting at `k`; returns the number of tokens it takes.
    func phrase(_ p: [W], at k: Int) -> Int? {
        for (j, word) in p.enumerated() {
            guard let t = at(k + j), rest(t, word) != nil else { return nil }
        }
        return p.count
    }

    func phrase(_ list: [[W]], at k: Int) -> Int? { list.lazy.compactMap { phrase($0, at: k) }.first }

    func matched<T>(_ list: [([W], T)], at k: Int) -> (Int, T)? {
        for (p, v) in list { if let n = phrase(p, at: k) { return (n, v) } }
        return nil
    }

    /// A leading number, in digits or words, and what follows it ("10'da" → (10, "da"), "dörtte" → (4, "te")).
    func number(_ token: String?) -> (Int, String)? {
        guard let token else { return nil }
        let digits = token.prefix { $0.isASCII && $0.isNumber }
        if !digits.isEmpty, digits.count <= 4, let n = Int(digits) {
            return (n, String(token.dropFirst(digits.count)).replacingOccurrences(of: "'", with: ""))
        }
        for (word, n) in w.numbers { if let r = rest(token, word) { return (n, r) } }
        return nil
    }

    func meridiem(_ token: String?) -> Bool? { first(token, w.meridiem.map { ($0.0, $0.pm) }) }
    func isMeridiemSuffix(_ s: String) -> Bool? { w.meridiem.first { $0.0.stem == s }?.pm }

    /// Next occurrence of a weekday; today's own name is ambiguous (today or a week later).
    func next(_ d: Weekday, includeToday: Bool) -> [Day] {
        let delta = (d.index - today.weekday.index + 7) % 7
        if delta == 0 { return includeToday ? [today, today.adding(days: 7)] : [today.adding(days: 7)] }
        return [today.adding(days: delta)]
    }

    /// "haftaya salı", "next Tuesday": that weekday in the next calendar week (weeks start on Monday),
    /// one reading on every day of the week.
    func nextWeek(_ d: Weekday) -> [Day] { [today.weekStart.adding(days: 7 + d.index)] }

    /// "gelecek cuma": next calendar week's, or a week after the coming one. Both when they differ.
    func nextWeekOrAfter(_ d: Weekday) -> [Day] {
        let comingPlusWeek = next(d, includeToday: false).last!.adding(days: 7)
        return Array(Set(nextWeek(d) + [comingPlusWeek])).sorted()
    }

    func weekendDays(next: Bool) -> [Day] {
        let sat = today.weekStart.adding(days: 5 + (next ? 7 : 0))
        let ds = [sat, sat.adding(days: 1)].filter { $0 >= today }
        return ds.isEmpty ? weekendDays(next: true) : ds
    }

    func dayOfMonth(_ n: Int) -> Day? {
        var y = today.year, m = today.month
        for _ in 0..<13 {
            if let d = Day(year: y, month: m, day: n), d >= today { return d }
            m += 1
            if m > 12 { m = 1; y += 1 }
        }
        return nil
    }

    func date(month m: Int, day n: Int) -> Day? {
        guard let d = Day(year: today.year, month: m, day: n) else { return Day(year: today.year + 1, month: m, day: n) }
        return d >= today ? d : Day(year: today.year + 1, month: m, day: n) ?? d
    }

    /// A later day replaces an earlier one ("cuma değil perşembe").
    mutating func setDays(_ d: [Day], weekend: Bool = false, week: Bool = false) {
        days = d
        self.weekend = weekend
        self.week = week
    }

    /// An hour, with a following "buçuk", am/pm or split suffix. `suffix` is the one on the number itself ("13'ten").
    mutating func setHour(_ h: Int, pm given: Bool? = nil, suffix: String = "") {
        var m = 0, mer = given, from = w.fromSuffixes.contains(suffix)
        if let t = at(i), let half = w.halfWords.lazy.compactMap({ rest(t, $0) }).first {
            i += 1; m = 30; from = from || w.fromSuffixes.contains(half)
        }
        if let x = meridiem(at(i)) { i += 1; mer = x }
        if let t = at(i)?.replacingOccurrences(of: "'", with: ""), w.hourSuffixes.contains(t) { i += 1; from = from || w.fromSuffixes.contains(t) }
        if isEnd { endHour = (h, m, mer); endExact = nil } else { hour = h; minute = m; pm = mer ?? pm; range = range || from }
        hourEnd = i
    }

    mutating func setExact(_ t: ClockTime, from: Bool = false) {
        if isEnd { endExact = t; endHour = nil } else { exact = t; range = range || from }
        hourEnd = i
    }

    /// A range is open and its start was read: the next time is its end.
    var isEnd: Bool { range && (hour != nil || exact != nil) }

    /// An hour suffix, or a "to" suffix where it can only be an end ("16'ya kadar", "beşe kadar").
    func isHourSuffix(_ r: String, before k: Int) -> Bool {
        w.hourSuffixes.contains(r) || w.toSuffixes.contains(r) && (range || any(at(k), w.deadlineWords))
    }

    /// A bare number at `k` opens a range: a link and another number follow, and not a unit or month ("2-3 gün").
    func opensRange(_ k: Int) -> Bool {
        guard let link = first(at(k + 1), w.rangeLinks.map { ($0.0, $0.afterStart) }), !link || rangeStart,
              number(at(k + 2)) != nil else { return false }
        return first(at(k + 3), w.units) == nil && first(at(k + 3), w.months) == nil
    }

    enum Marker { case next, coming, this }

    /// Weekday, weekend or week after a marker word ("haftaya salı", "this weekend", "next week").
    /// `twoReadings`: a next-week word whose weekday keeps both readings ("gelecek cuma").
    mutating func afterMarker(_ k: Int, _ marker: Marker, twoReadings: Bool = false) -> Bool {
        let nextWeekend = marker == .next
        if let d = first(at(k), w.weekdays) {
            i = k + 1
            switch marker {
            case .next: setDays(twoReadings ? nextWeekOrAfter(d) : nextWeek(d))
            case .coming: setDays(next(d, includeToday: false))
            case .this: setDays([next(d, includeToday: true)[0]])
            }
            return true
        }
        if let n = phrase(w.weekendPhrases, at: k) { i = k + n; setDays(weekendDays(next: nextWeekend), weekend: true); return true }
        if any(at(k), w.weekendWords) { i = k + 1; setDays(weekendDays(next: nextWeekend), weekend: true); return true }
        if marker != .coming, any(at(k), w.weekWords) {
            i = k + 1
            setDays([today.weekStart.adding(days: marker == .next ? 7 : 0)], week: true)
            return true
        }
        return false
    }

    mutating func read() -> DateReading? {
        let nextMonday = today.weekStart.adding(days: 7)
        while i < tokens.count {
            let t = tokens[i]
            let k = i
            i += 1
            if any(t, w.rangeStarts) { rangeStart = true; continue }
            // A link right after an hour opens a range ("13 ile 15", "2 until 4"); "until Monday" stays a deadline.
            if hourEnd == k, let link = first(t, w.rangeLinks.map { ($0.0, $0.afterStart) }), !link || rangeStart {
                range = true; linkEnd = i; continue
            }
            // "kadar" closing a range ("13'ten 15'e kadar") is its end, not a deadline.
            if any(t, w.deadlineWords) { if !range { deadline = true }; continue }
            if any(t, w.repeatWords) { repeating = true; continue }
            if let n = phrase(w.undatedPhrases, at: k) { i = k + n; undated = true; continue }
            if let m = matched(w.exactPhrases, at: k) {
                i = k + m.0
                if !isEnd { part = nil }
                setExact(m.1)
                continue
            }
            if let m = matched(w.partPhrases, at: k) { i = k + m.0; if range { endPart = m.1 } else { part = m.1 }; continue }
            if let m = matched(w.offsetPhrases, at: k) { i = k + m.0; setDays([today.adding(days: m.1)]); continue }
            if let n = phrase(w.weekendPhrases, at: k) { i = k + n; setDays(weekendDays(next: false), weekend: true); continue }
            if let alone = first(t, w.nextMarkers.map { ($0.0, $0.alone) }) {
                if afterMarker(k + 1, .next, twoReadings: any(t, w.twoReadingNextMarkers)) { continue }
                if let o = first(at(k + 1), w.dayOffsets.map { ($0.0, $0.1) }), o == 0 { i = k + 2; setDays([today.adding(days: 7)]); continue }
                if alone { setDays([nextMonday], week: true) }
                continue
            }
            if any(t, w.comingMarkers), afterMarker(k + 1, .coming) { continue }
            if any(t, w.thisMarkers) {
                if afterMarker(k + 1, .this) { continue }
                if let p = first(at(k + 1), w.parts) { i = k + 2; setDays([today]); part = p; continue }
            }
            if any(t, w.dayOfMonthMarkers), let n = number(at(k + 1))?.0, let d = dayOfMonth(n) { i = k + 2; setDays([d]); continue }
            if any(t, w.inWords), let n = number(at(k + 1))?.0 ?? (any(at(k + 1), w.articles) ? 1 : nil),
               let u = first(at(k + 2), w.units) {
                i = k + 3; setDays([today.adding(days: n * u)]); continue
            }
            if let o = w.dayOffsets.first(where: { rest(t, $0.0) != nil }) {
                setDays([today.adding(days: o.1)])
                if let p = o.2 { part = p }
                continue
            }
            if let d = first(t, w.weekdays) { setDays(next(d, includeToday: true)); continue }
            if any(t, w.weekendWords) { setDays(weekendDays(next: false), weekend: true); continue }
            // A part of day said after the start of a range belongs to the end ("13'ten akşam on buçuğa").
            if let p = first(t, w.parts) { if range { endPart = p } else { part = p }; continue }
            if let m = first(t, w.months), let x = number(at(k + 1)), x.1.isEmpty || w.ordinalSuffixes.contains(x.1), let d = date(month: m, day: x.0) {
                i = k + 2; setDays([d]); continue
            }
            if let d = Day(iso: t) { setDays([d]); continue }
            if clock(t) { continue }
            if any(t, w.hourMarkers), let x = number(at(k + 1)), x.0 <= 23,
               x.1.isEmpty || isHourSuffix(x.1, before: k + 2) || isMeridiemSuffix(x.1) != nil {
                i = k + 2
                setHour(x.0, pm: isMeridiemSuffix(x.1), suffix: x.1)
                continue
            }
            guard let num = number(t) else { continue }
            var (n, r) = num
            // "on bir", "yirmi üç", "twenty one": tens and a unit.
            if n % 10 == 0, n >= 10, r.isEmpty, let u = number(at(k + 1)), (1...9).contains(u.0) { i = k + 2; n += u.0; r = u.1 }
            if r.isEmpty, let u = first(at(i), w.units), any(at(i + 1), w.laterWords) { i += 2; setDays([today.adding(days: n * u)]); continue }
            if r.isEmpty || w.ordinalSuffixes.contains(r), let m = first(at(i), w.months), let d = date(month: m, day: n) { i += 1; setDays([d]); continue }
            if w.ordinalSuffixes.contains(r), any(at(i), w.linkWords), let m = first(at(i + 1), w.months), let d = date(month: m, day: n) {
                i += 2; setDays([d]); continue  // "3rd of December"
            }
            if w.ordinalSuffixes.contains(r), let d = dayOfMonth(n) { setDays([d]); continue }
            guard n <= 23 else { continue }
            if let m = isMeridiemSuffix(r) { setHour(n, pm: m); continue }
            let suffixed = isHourSuffix(r, before: i)
            let followed = meridiem(at(i)) != nil || any(at(i), w.halfWords) || at(i).map { w.hourSuffixes.contains($0.replacingOccurrences(of: "'", with: "")) } ?? false
            let afterPart = r.isEmpty && first(at(k - 1), w.parts) != nil  // "akşam 5"
            // In a range: "13-15", "from 2", "between 2 and 4", "until 4" after a start.
            let inRange = linkEnd == k || rangeStart && hour == nil && exact == nil || opensRange(i - 1)
            if suffixed || (r.isEmpty && (followed || afterPart || inRange)) { setHour(n, suffix: r); continue }
        }
        return compose()
    }

    /// "23:59", "17.30", "19:00'da", "5:30pm". A two-digit hour is read as 24-hour time.
    mutating func clock(_ token: String) -> Bool {
        var core = token.split(separator: "'").first.map(String.init) ?? token
        var mer: Bool?
        for (m, isPM) in w.meridiem where core.hasSuffix(m.stem) && core.count > m.stem.count {
            core = String(core.dropLast(m.stem.count)); mer = isPM; break
        }
        let p = core.split(omittingEmptySubsequences: false, whereSeparator: { $0 == ":" || $0 == "." })
        guard p.count == 2, (1...2).contains(p[0].count), p[1].count == 2, p.allSatisfy({ $0.allSatisfy { $0.isASCII && $0.isNumber } }),
              let h = Int(p[0]), let m = Int(p[1]), h <= 23, m <= 59 else { return false }
        if mer == nil, let next = meridiem(at(i)) { i += 1; mer = next }
        let suffix = token.split(separator: "'").dropFirst().first.map(String.init) ?? ""
        if p[0].count == 2 && mer == nil || h >= 13 {
            setExact(ClockTime(hour: h, minute: m)!, from: w.fromSuffixes.contains(suffix))
        } else if isEnd {
            endHour = (h, m, mer); endExact = nil; hourEnd = i
        } else {
            hour = h; minute = m; pm = mer; hourEnd = i
            range = range || w.fromSuffixes.contains(suffix)
        }
        return true
    }

    /// The clock times the spoken hour can mean.
    func times() -> [ClockTime] {
        if let exact { return [exact] }
        guard let h = hour else { return [] }
        return Self.times(h, minute, pm: pm, part: part)
    }

    /// The end of a range: with no am/pm or part of day, both halves of the day; the one after the start is taken.
    func endTimes() -> [ClockTime] {
        if let endExact { return [endExact] }
        guard let e = endHour else { return [] }
        if e.pm == nil, endPart == nil, (1...11).contains(e.h) { return [e.h, e.h + 12].compactMap { ClockTime(hour: $0, minute: e.minute) } }
        return Self.times(e.h, e.minute, pm: e.pm, part: endPart)
    }

    static func times(_ h: Int, _ minute: Int, pm: Bool?, part: PartOfDay?) -> [ClockTime] {
        let hours: [Int]
        if let pm {
            hours = [pm ? (h < 12 ? h + 12 : h) : (h == 12 ? 0 : h)]
        } else {
            switch part {
            case .morning?: hours = [h == 12 ? 0 : h]
            case .noon?: hours = [h <= 3 ? h + 12 : h]
            case .afternoon?, .evening?: hours = [h < 12 ? h + 12 : h]
            case .night?: hours = [(8...11).contains(h) ? h + 12 : h == 12 ? 0 : h]
            case nil: hours = h >= 12 || h == 0 ? [h] : h <= 6 ? [h + 12] : [h, h + 12]
            }
        }
        return hours.compactMap { ClockTime(hour: $0 % 24, minute: minute) }
    }

    /// Minutes from a start forward to the nearest end (an end after midnight counts from the start's day).
    static func span(_ start: ClockTime, _ ends: [ClockTime]) -> (minutes: Int, end: ClockTime)? {
        ends.map { e -> (minutes: Int, end: ClockTime) in
            let d = (e.minutes - start.minutes + 1440) % 1440
            return (d == 0 ? 1440 : d, e)
        }.min { $0.minutes < $1.minutes }
    }

    static func partEnd(_ p: PartOfDay) -> Int {
        switch p {
        case .morning: return 12 * 60
        case .noon: return 14 * 60
        case .afternoon: return 17 * 60
        case .evening: return 22 * 60
        case .night: return 24 * 60
        }
    }

    func compose() -> DateReading? {
        guard var r = composeOnce() else { return nil }
        r.isRepeating = repeating
        return r
    }

    func composeOnce() -> DateReading? {
        if week, let d = days?.first { return DateReading(isDeadline: deadline, isUndated: false, isWeek: true, candidates: [Moment(d)]) }
        var times = times()
        let ends = endTimes()
        if times.count > 1, !ends.isEmpty {
            // "9'dan akşam 8'e": the start that makes the shorter span (09:00, not 21:00). A tie stays two readings.
            let best = times.compactMap { Self.span($0, ends)?.minutes }.min()
            times = times.filter { Self.span($0, ends)?.minutes == best }
        }
        var moments: [Moment]
        if let days, !days.isEmpty {
            let ds = weekend && deadline ? [days.last!] : days  // "hafta sonuna kadar", "by the weekend" = by Sunday
            moments = ds.flatMap { d in times.isEmpty ? [Moment(d, part: part)] : times.map { Moment(d, time: $0) } }
            let upcoming = moments.filter { !($0.day == today && ($0.time.map { $0.minutes < now.time.minutes } ?? false)) }
            if !upcoming.isEmpty { moments = upcoming }
        } else if !times.isEmpty {
            moments = times.map { Moment($0.minutes > now.time.minutes ? today : today.adding(days: 1), time: $0) }
        } else if let part {
            moments = [Moment(Self.partEnd(part) > now.time.minutes ? today : today.adding(days: 1), part: part)]
        } else if undated {
            return DateReading(isDeadline: false, isUndated: true, candidates: [])
        } else {
            return nil
        }
        if let h = hour, (9...11).contains(h), exact == nil, pm == nil, part == nil, endPart != .evening, endPart != .night {
            // A bare 9, 10 or 11 with no evening or night word is the morning one: a needless question costs
            // more than a wrong reading he sees said back, and 23:00 is said as "gece 11". On a day whose morning
            // time has passed (today), the evening one is left.
            let mornings = Set(moments.filter { ($0.time?.hour ?? 12) < 12 }.map(\.day))
            moments = moments.filter { ($0.time?.hour ?? 0) < 12 || !mornings.contains($0.day) }
        }
        let starts = Set(moments.compactMap(\.time))
        let end = starts.count == 1 ? Self.span(starts.first!, ends)?.end : nil
        return DateReading(isDeadline: deadline, isUndated: false, candidates: Array(Set(moments)).sorted(), end: end)
    }
}
