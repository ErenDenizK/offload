/// The date and time vocabulary, one table per language. Tables are data only; the reader in
/// `Dates.swift` is generic and never names a word itself. All words are written folded
/// (lowercase, Turkish letters to ASCII: ç→c, ğ→g, ı→i, ö→o, ş→s, ü→u), because transcripts drop
/// Turkish letters as often as they keep them; `fold` turns spoken text into the same form.
public struct DateWords: Sendable {
    /// A word and how many letters of suffix may follow it ("salıya" = "sali" + 2, "Friday'e").
    struct W: Sendable {
        let stem: String
        let suffix: Int
        init(_ stem: String, _ suffix: Int) {
            self.stem = stem
            self.suffix = suffix
        }
    }

    var dayOffsets: [(W, Int, PartOfDay?)] = []
    /// Several words that mean a day offset ("öbür gün", "day after tomorrow").
    var offsetPhrases: [([W], Int)] = []
    var weekdays: [(W, Weekday)] = []
    var months: [(W, Int)] = []
    var numbers: [(W, Int)] = []
    /// Words meaning "one" only inside a relative phrase ("in a week").
    var articles: [W] = []
    var parts: [(W, PartOfDay)] = []
    var partPhrases: [([W], PartOfDay)] = []
    var exactPhrases: [([W], ClockTime)] = []
    /// "haftaya", "next": before a weekday = next week's; `alone` = the word itself means next week.
    var nextMarkers: [(W, alone: Bool)] = []
    /// Next-week words whose weekday keeps two readings ("gelecek cuma": the coming one or the one after).
    var twoReadingNextMarkers: [W] = []
    /// "önümüzdeki", "coming": the next one strictly after today.
    var comingMarkers: [W] = []
    /// "bu", "this": the next one, today included.
    var thisMarkers: [W] = []
    var weekWords: [W] = []
    var weekendWords: [W] = []
    var weekendPhrases: [[W]] = []
    var deadlineWords: [W] = []
    var hourMarkers: [W] = []
    var halfWords: [W] = []
    /// Suffixes after an hour number that make it a clock hour ("dörtte", "10'da", "13'ten").
    var hourSuffixes: Set<String> = []
    /// Hour suffixes that open a range: the hour is its start ("13'ten").
    var fromSuffixes: Set<String> = []
    /// Suffixes that make an hour the end of a range ("16'ya", "beşe"): read only inside a range or before a deadline word.
    var toSuffixes: Set<String> = []
    /// "from", "between": a bare number after it is the start of a range.
    var rangeStarts: [W] = []
    /// Between the start and the end of a range ("ile", "-", "to", "until"); `afterStart` = only after a `rangeStarts` word ("and").
    var rangeLinks: [(W, afterStart: Bool)] = []
    var ordinalSuffixes: Set<String> = []
    /// Between an ordinal and a month ("3rd of December").
    var linkWords: [W] = []
    var meridiem: [(W, pm: Bool)] = []
    var dayOfMonthMarkers: [W] = []
    var units: [(W, days: Int)] = []
    /// Lengths of time the reader does not compute ("iki saat", "ten minutes", "bir ay"): only so that
    /// his words and the said words match across the two languages. Keyed by a name shared by both tables.
    var otherUnits: [(W, String)] = []
    /// "sonra", "later": after "number unit".
    var laterWords: [W] = []
    /// "in": before "number unit".
    var inWords: [W] = []
    var undatedPhrases: [[W]] = []
    /// "her", "every": the words describe a repetition, which this table does not compute.
    var repeatWords: [W] = []

    // Display data for the prompt table.
    var weekdayNames: [String] = []
    var monthNames: [String] = []
    var labels: [String] = []

    public static let turkish: DateWords = {
        var t = DateWords()
        t.dayOffsets = [(W("bugun", 4), 0, nil), (W("yarin", 4), 1, nil)]
        t.offsetPhrases = [([W("obur", 0), W("gun", 2)], 2), ([W("yarindan", 0), W("sonra", 0)], 2)]
        t.weekdays = [(W("pazartesi", 4), .mon), (W("cumartesi", 4), .sat), (W("carsamba", 4), .wed),
                      (W("persembe", 4), .thu), (W("sali", 4), .tue), (W("cuma", 4), .fri), (W("pazar", 4), .sun)]
        t.months = ["ocak", "subat", "mart", "nisan", "mayis", "haziran", "temmuz", "agustos", "eylul", "ekim", "kasim", "aralik"]
            .enumerated().map { (W($1, 3), $0 + 1) }
        t.numbers = [("dokuz", 9), ("sekiz", 8), ("yirmi", 20), ("otuz", 30), ("dort", 4), ("yedi", 7), ("alti", 6),
                     ("bes", 5), ("bir", 1), ("iki", 2), ("uc", 3), ("on", 10)].map { (W($0.0, 9), $0.1) }
        t.parts = [(W("sabah", 3), .morning), (W("oglen", 3), .noon), (W("ogle", 3), .noon), (W("aksam", 3), .evening), (W("gece", 3), .night)]
        t.partPhrases = [([W("ogleden", 0), W("sonra", 0)], .afternoon)]
        t.exactPhrases = [([W("gece", 0), W("yarisi", 2)], ClockTime(hour: 23, minute: 59)!)]
        t.nextMarkers = [(W("haftaya", 0), alone: true), (W("gelecek", 0), alone: false)]
        t.twoReadingNextMarkers = [W("gelecek", 0)]
        t.comingMarkers = [W("onumuzdeki", 0)]
        t.thisMarkers = [W("bu", 0)]
        t.weekWords = [W("hafta", 2)]
        t.weekendPhrases = [[W("hafta", 0), W("sonu", 3)]]
        t.deadlineWords = [W("kadar", 0), W("teslim", 3), W("deadline", 3)]
        t.hourMarkers = [W("saat", 0)]
        // "buçuk" and its softened stem ("buçuğa").
        t.halfWords = [W("bucuk", 3), W("bucug", 2)]
        // At an hour ("10'da") or from an hour ("13'ten").
        t.hourSuffixes = ["de", "da", "te", "ta", "den", "dan", "ten", "tan"]
        t.fromSuffixes = ["den", "dan", "ten", "tan"]
        t.toSuffixes = ["a", "e", "ya", "ye"]
        t.rangeLinks = [(W("ile", 0), afterStart: false), (W("-", 0), afterStart: false)]
        t.dayOfMonthMarkers = [W("ayin", 0)]
        t.units = [(W("gun", 2), days: 1), (W("hafta", 2), days: 7)]
        t.otherUnits = [(W("saat", 3), "hour"), (W("dakika", 3), "minute"), (W("ay", 3), "month")]
        t.laterWords = [W("sonra", 3)]
        t.undatedPhrases = [[W("bir", 0), W("ara", 0)]]
        t.repeatWords = [W("her", 0)]
        t.weekdayNames = ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"]
        t.monthNames = ["Oca", "Şub", "Mar", "Nis", "May", "Haz", "Tem", "Ağu", "Eyl", "Eki", "Kas", "Ara"]
        t.labels = ["bugün", "yarın", "öbür gün"]
        return t
    }()

    public static let english: DateWords = {
        var e = DateWords()
        e.dayOffsets = [(W("today", 3), 0, nil), (W("tonight", 3), 0, .evening), (W("tomorrow", 3), 1, nil),
                        (W("tmrw", 0), 1, nil), (W("tmr", 0), 1, nil)]
        e.offsetPhrases = [([W("day", 0), W("after", 0), W("tomorrow", 3)], 2)]
        let days: [(String, String, Weekday)] = [("monday", "mon", .mon), ("tuesday", "tue", .tue), ("wednesday", "wed", .wed),
                                                 ("thursday", "thu", .thu), ("friday", "fri", .fri), ("saturday", "sat", .sat),
                                                 ("sunday", "sun", .sun)]
        // "sat" and "sun" are left out: in mixed speech they are Turkish verbs (sat = sell).
        e.weekdays = days.map { (W($0.0, 3), $0.2) } + days.filter { $0.2 != .sat && $0.2 != .sun }.map { (W($0.1, 0), $0.2) }
            + [(W("tues", 0), .tue), (W("thur", 0), .thu), (W("thurs", 0), .thu)]
        let months = ["january", "february", "march", "april", "may", "june", "july", "august", "september", "october", "november", "december"]
        e.months = months.enumerated().map { (W($1, 3), $0 + 1) }
            + ["jan", "feb", "mar", "apr", "jun", "jul", "aug", "sep", "sept", "oct", "nov", "dec"].map { a in
                (W(a, 0), months.firstIndex { $0.hasPrefix(a) }! + 1)
            }
        e.numbers = [("one", 1), ("two", 2), ("three", 3), ("four", 4), ("five", 5), ("six", 6), ("seven", 7), ("eight", 8),
                     ("nine", 9), ("ten", 10), ("eleven", 11), ("twelve", 12), ("twenty", 20), ("thirty", 30)].map { (W($0.0, 0), $0.1) }
        e.articles = [W("a", 0), W("an", 0)]
        e.parts = [(W("morning", 1), .morning), (W("afternoon", 1), .afternoon), (W("evening", 1), .evening), (W("night", 1), .night)]
        e.exactPhrases = [([W("noon", 0)], ClockTime(hour: 12, minute: 0)!), ([W("midday", 0)], ClockTime(hour: 12, minute: 0)!),
                          ([W("midnight", 0)], ClockTime(hour: 23, minute: 59)!)]
        e.nextMarkers = [(W("next", 0), alone: false)]
        e.comingMarkers = [W("coming", 0), W("upcoming", 0)]
        e.thisMarkers = [W("this", 0)]
        e.weekWords = [W("week", 0)]
        e.weekendWords = [W("weekend", 3)]
        e.deadlineWords = [W("by", 0), W("until", 0), W("till", 0), W("due", 0), W("deadline", 3), W("before", 0)]
        e.hourMarkers = [W("at", 0)]
        e.hourSuffixes = ["oclock"]
        e.rangeStarts = [W("from", 0), W("between", 0)]
        e.rangeLinks = [(W("to", 0), afterStart: false), (W("until", 0), afterStart: false), (W("till", 0), afterStart: false),
                        (W("-", 0), afterStart: false), (W("and", 0), afterStart: true)]
        e.ordinalSuffixes = ["st", "nd", "rd", "th"]
        e.linkWords = [W("of", 0)]
        e.meridiem = [(W("am", 0), pm: false), (W("a.m", 0), pm: false), (W("pm", 0), pm: true), (W("p.m", 0), pm: true)]
        e.units = [(W("day", 1), days: 1), (W("week", 1), days: 7)]
        e.otherUnits = [(W("hour", 1), "hour"), (W("hr", 1), "hour"), (W("minute", 1), "minute"), (W("min", 1), "minute"), (W("month", 1), "month")]
        e.laterWords = [W("later", 0)]
        e.inWords = [W("in", 0)]
        e.undatedPhrases = [[W("someday", 0)], [W("sometime", 0)], [W("at", 0), W("some", 0), W("point", 0)]]
        e.repeatWords = [W("every", 0), W("each", 0)]
        e.weekdayNames = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        e.monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        e.labels = ["today", "tomorrow", "day after tomorrow"]
        return e
    }()

    /// Both tables at once, for Turkish speech with English words in it.
    public static let mixed: DateWords = turkish.merged(with: english)

    func merged(with o: DateWords) -> DateWords {
        func byLength<T>(_ a: [(W, T)]) -> [(W, T)] { a.sorted { $0.0.stem.count > $1.0.stem.count } }
        var m = self
        m.dayOffsets = (dayOffsets + o.dayOffsets).sorted { $0.0.stem.count > $1.0.stem.count }
        m.offsetPhrases += o.offsetPhrases
        m.weekdays = byLength(weekdays + o.weekdays)
        m.months = byLength(months + o.months)
        m.numbers = byLength(numbers + o.numbers)
        m.articles += o.articles
        m.parts = byLength(parts + o.parts)
        m.partPhrases += o.partPhrases
        m.exactPhrases += o.exactPhrases
        m.nextMarkers += o.nextMarkers
        m.twoReadingNextMarkers += o.twoReadingNextMarkers
        m.comingMarkers += o.comingMarkers
        m.thisMarkers += o.thisMarkers
        m.weekWords += o.weekWords
        m.weekendWords += o.weekendWords
        m.weekendPhrases += o.weekendPhrases
        m.deadlineWords += o.deadlineWords
        m.hourMarkers += o.hourMarkers
        m.halfWords += o.halfWords
        m.hourSuffixes.formUnion(o.hourSuffixes)
        m.fromSuffixes.formUnion(o.fromSuffixes)
        m.toSuffixes.formUnion(o.toSuffixes)
        m.rangeStarts += o.rangeStarts
        m.rangeLinks += o.rangeLinks
        m.ordinalSuffixes.formUnion(o.ordinalSuffixes)
        m.linkWords += o.linkWords
        m.meridiem += o.meridiem
        m.dayOfMonthMarkers += o.dayOfMonthMarkers
        m.units = byLength(units + o.units)
        m.otherUnits = byLength(otherUnits + o.otherUnits)
        m.laterWords += o.laterWords
        m.inWords += o.inWords
        m.undatedPhrases += o.undatedPhrases
        m.repeatWords += o.repeatWords
        m.weekdayNames = zip(weekdayNames, o.weekdayNames).map { "\($0)/\($1)" }
        m.monthNames = zip(monthNames, o.monthNames).map { "\($0)/\($1)" }
        m.labels = zip(labels, o.labels).map { "\($0)/\($1)" }
        return m
    }
}
