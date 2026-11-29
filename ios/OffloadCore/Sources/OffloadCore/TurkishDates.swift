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
    /// "...'e kadar", "deadline", "teslim": the moment is a deadline, not a day to do it.
    public var isDeadline: Bool
    /// "bir ara": said to have no date.
    public var isUndated: Bool
    public var candidates: [Moment]
    public var isAmbiguous: Bool { candidates.count > 1 }
}

/// Turkish date and time words, resolved by code against an injected `Now` (the model never does
/// calendar math). The week starts on Monday.
public enum TurkishDates {
    public static func resolve(_ text: String, now: Now) -> DateReading? {
        var r = Reader(tokens: tokenize(text), now: now)
        return r.read()
    }

    /// The lines the prompt carries so the model can copy a date instead of computing one.
    public static func promptTable(now: Now, days: Int = 14) -> [String] {
        let names = ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"]
        let months = ["Oca", "Şub", "Mar", "Nis", "May", "Haz", "Tem", "Ağu", "Eyl", "Eki", "Kas", "Ara"]
        return (0..<days).map { i in
            let d = now.day.adding(days: i)
            let label = i == 0 ? "bugün" : i == 1 ? "yarın" : i == 2 ? "öbür gün" : ""
            return "\(d.iso) \(names[d.weekday.index]) \(d.day) \(months[d.month - 1])" + (label.isEmpty ? "" : " (\(label))")
        }
    }

    // MARK: - Words

    static let weekdays: [(String, Weekday)] = [  // longer stems first: "cumartesi" before "cuma"
        ("pazartesi", .mon), ("cumartesi", .sat), ("çarşamba", .wed), ("perşembe", .thu),
        ("salı", .tue), ("cuma", .fri), ("pazar", .sun),
    ]
    static let months = ["ocak", "şubat", "mart", "nisan", "mayıs", "haziran", "temmuz", "ağustos", "eylül", "ekim", "kasım", "aralık"]
    static let numberWords: [(String, Int)] = [
        ("dokuz", 9), ("sekiz", 8), ("yirmi", 20), ("otuz", 30), ("dört", 4), ("yedi", 7), ("altı", 6),
        ("beş", 5), ("bir", 1), ("iki", 2), ("üç", 3), ("on", 10),
    ]
    static let parts: [(String, PartOfDay)] = [("sabah", .morning), ("öğlen", .noon), ("öğle", .noon), ("akşam", .evening), ("gece", .night)]
    /// The minute a part of the day is over (used when no day was said).
    static func partEnd(_ p: PartOfDay) -> Int {
        switch p {
        case .morning: return 12 * 60
        case .noon: return 14 * 60
        case .afternoon: return 17 * 60
        case .evening: return 22 * 60
        case .night: return 24 * 60
        }
    }

    static func tokenize(_ text: String) -> [String] {
        let lowered = text.replacingOccurrences(of: "İ", with: "i").replacingOccurrences(of: "I", with: "ı")
            .lowercased().replacingOccurrences(of: "’", with: "'")
        let cleaned = lowered.map { c -> Character in ",;!?\"()".contains(c) ? " " : c }
        return String(cleaned).split(whereSeparator: \.isWhitespace).map { t in
            var s = String(t)
            while s.hasSuffix(".") { s.removeLast() }
            return s
        }.filter { !$0.isEmpty }
    }

    /// "salıya" → .tue. The rest after the stem must look like a short suffix.
    static func weekday(_ token: String) -> Weekday? {
        let t = token.replacingOccurrences(of: "'", with: "")
        return weekdays.first { t.hasPrefix($0.0) && t.count - $0.0.count <= 4 }?.1
    }

    static func month(_ token: String) -> Int? {
        let t = token.replacingOccurrences(of: "'", with: "")
        return months.firstIndex { t.hasPrefix($0) && t.count - $0.count <= 3 }.map { $0 + 1 }
    }

    static func part(_ token: String) -> PartOfDay? {
        parts.first { token.hasPrefix($0.0) && token.count - $0.0.count <= 3 }?.1
    }

    /// A leading number, in digits or words, and what follows it ("10'da" → (10, "da"), "dörtte" → (4, "te")).
    static func number(_ token: String) -> (Int, String)? {
        let digits = token.prefix(while: \.isNumber)
        if !digits.isEmpty, digits.allSatisfy(\.isASCII), let n = Int(digits) {
            return (n, String(token.dropFirst(digits.count)).replacingOccurrences(of: "'", with: ""))
        }
        for (w, n) in numberWords where token.hasPrefix(w) {
            return (n, String(token.dropFirst(w.count)).replacingOccurrences(of: "'", with: ""))
        }
        return nil
    }

    static let locative: Set<String> = ["de", "da", "te", "ta"]

    /// "23:59", "16.30", "19:00'da".
    static func clock(_ token: String) -> ClockTime? {
        let core = token.split(separator: "'").first.map(String.init) ?? token
        let p = core.split(whereSeparator: { $0 == ":" || $0 == "." })
        guard p.count == 2, (1...2).contains(p[0].count), p[1].count == 2,
              let h = Int(p[0]), let m = Int(p[1]) else { return nil }
        return ClockTime(hour: h, minute: m)
    }
}

private struct Reader {
    let tokens: [String]
    let now: Now
    var i = 0
    var days: [Day]?
    var weekend = false
    var part: PartOfDay?
    var exact: ClockTime?
    var hour: Int?
    var minute = 0
    var deadline = false
    var undated = false

    init(tokens: [String], now: Now) {
        self.tokens = tokens
        self.now = now
    }

    var today: Day { now.day }
    func at(_ k: Int) -> String? { k < tokens.count ? tokens[k] : nil }

    /// Next occurrence of a weekday; today's own name is ambiguous (today or a week later).
    func next(_ w: Weekday, includeToday: Bool) -> [Day] {
        let delta = (w.index - today.weekday.index + 7) % 7
        if delta == 0 { return includeToday ? [today, today.adding(days: 7)] : [today.adding(days: 7)] }
        return [today.adding(days: delta)]
    }

    /// "haftaya salı": the Tuesday of next week, or a week after the coming Tuesday. Both when they differ.
    func nextWeek(_ w: Weekday) -> [Day] {
        let calendarWeek = today.weekStart.adding(days: 7 + w.index)
        let comingPlusWeek = next(w, includeToday: false).last!.adding(days: 7)
        return Array(Set([calendarWeek, comingPlusWeek])).sorted()
    }

    func weekendDays(nextWeek: Bool) -> [Day] {
        let sat = today.weekStart.adding(days: 5 + (nextWeek ? 7 : 0))
        return [sat, sat.adding(days: 1)].filter { $0 >= today }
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

    mutating func setDays(_ d: [Day]) {
        days = d  // a later day replaces an earlier one ("cuma değil perşembe")
        weekend = false
    }

    mutating func read() -> DateReading? {
        while i < tokens.count {
            let t = tokens[i]
            i += 1
            switch t {
            case "kadar", "deadline", "deadline'ı", "teslim", "teslimi": deadline = true; continue
            default: break
            }
            if t.hasPrefix("bugün") { setDays([today]); continue }
            if t.hasPrefix("yarın") {
                if at(i) == "sonra" { i += 1; setDays([today.adding(days: 2)]) } else { setDays([today.adding(days: 1)]) }
                continue
            }
            if t == "öbür", let n = at(i), n.hasPrefix("gün") { i += 1; setDays([today.adding(days: 2)]); continue }
            if t == "haftaya" || t == "gelecek" {
                if let n = at(i), let w = TurkishDates.weekday(n) { i += 1; setDays(nextWeek(w)); continue }
                if let n = at(i), n.hasPrefix("bugün") { i += 1; setDays([today.adding(days: 7)]); continue }
                if at(i) == "hafta", let n = at(i + 1), n.hasPrefix("sonu") { i += 2; setDays(weekendDays(nextWeek: true)); weekend = true; continue }
                continue
            }
            if t == "önümüzdeki", let n = at(i), let w = TurkishDates.weekday(n) { i += 1; setDays(next(w, includeToday: false)); continue }
            if t == "bu", let n = at(i), let w = TurkishDates.weekday(n) { i += 1; setDays([next(w, includeToday: true)[0]]); continue }
            if t == "bu", let n = at(i), let p = TurkishDates.part(n) { i += 1; setDays([today]); part = p; continue }
            if t == "hafta", let n = at(i), n.hasPrefix("sonu") {
                i += 1
                setDays(weekendDays(nextWeek: false).isEmpty ? weekendDays(nextWeek: true) : weekendDays(nextWeek: false))
                weekend = true
                continue
            }
            if t == "ayın", let n = at(i), let d = TurkishDates.number(n)?.0, let day = dayOfMonth(d) { i += 1; setDays([day]); continue }
            if t == "bir", at(i) == "ara" { i += 1; undated = true; continue }
            if t == "öğleden", at(i) == "sonra" { i += 1; part = .afternoon; continue }
            if let w = TurkishDates.weekday(t) { setDays(next(w, includeToday: true)); continue }
            if let p = TurkishDates.part(t) { part = p; continue }
            if let c = TurkishDates.clock(t) { exact = c; continue }
            if t == "saat", let n = at(i), let h = TurkishDates.number(n)?.0, h <= 23 { i += 1; setHour(h); continue }
            if let num = TurkishDates.number(t) {
                let (n, rest) = num
                if rest.isEmpty || TurkishDates.locative.contains(rest) {
                    if let u = at(i), u.hasPrefix("gün") || u == "hafta", let s = at(i + 1), s.hasPrefix("sonra") {
                        i += 2
                        setDays([today.adding(days: u == "hafta" ? 7 * n : n)])
                        continue
                    }
                    if rest.isEmpty, let m = at(i).flatMap(TurkishDates.month), let d = Day(year: today.year, month: m, day: n) {
                        i += 1
                        setDays([d >= today ? d : Day(year: today.year + 1, month: m, day: n) ?? d])
                        continue
                    }
                    if n == 10, rest.isEmpty, let u = at(i), let k = TurkishDates.number(u), k.0 <= 2, TurkishDates.locative.contains(k.1) {
                        i += 1
                        setHour(10 + k.0)  // "on birde", "on ikide"
                        continue
                    }
                    let half = at(i)?.hasPrefix("buçuk") ?? false
                    let afterPart = rest.isEmpty && i >= 2 && TurkishDates.part(tokens[i - 2]) != nil  // "akşam 7"
                    if TurkishDates.locative.contains(rest) || half || afterPart, n <= 23 { setHour(n); continue }
                }
            }
        }
        return compose()
    }

    mutating func setHour(_ h: Int) {
        hour = h
        if let n = at(i), n.hasPrefix("buçuk") { i += 1; minute = 30 } else { minute = 0 }
    }

    /// The clock times the spoken hour can mean, given the part of day.
    func times() -> [ClockTime] {
        if let exact { return [exact] }
        guard let h = hour else { return [] }
        let hours: [Int]
        switch part {
        case .morning?: hours = [h == 12 ? 0 : h]
        case .noon?: hours = [h <= 3 ? h + 12 : h]
        case .afternoon?, .evening?: hours = [h < 12 ? h + 12 : h]
        case .night?: hours = [(8...11).contains(h) ? h + 12 : h == 12 ? 0 : h]
        case nil: hours = h >= 12 || h == 0 ? [h] : h <= 6 ? [h + 12] : [h, h + 12]
        }
        return hours.compactMap { ClockTime(hour: $0 % 24, minute: minute) }
    }

    func compose() -> DateReading? {
        let times = times()
        var moments: [Moment]
        if let days {
            var ds = days
            if weekend && deadline { ds = [ds.last!] }  // "hafta sonuna kadar" = by Sunday
            moments = ds.flatMap { d in times.isEmpty ? [Moment(d, part: part)] : times.map { Moment(d, time: $0) } }
            let upcoming = moments.filter { !($0.day == today && ($0.time.map { $0.minutes < now.time.minutes } ?? false)) }
            if !upcoming.isEmpty { moments = upcoming }
        } else if !times.isEmpty {
            moments = times.map { Moment($0.minutes > now.time.minutes ? today : today.adding(days: 1), time: $0) }
        } else if let part {
            moments = [Moment(TurkishDates.partEnd(part) > now.time.minutes ? today : today.adding(days: 1), part: part)]
        } else if undated {
            return DateReading(isDeadline: false, isUndated: true, candidates: [])
        } else {
            return nil
        }
        return DateReading(isDeadline: deadline, isUndated: false, candidates: Array(Set(moments)).sorted())
    }
}
