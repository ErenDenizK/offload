import Foundation
import OffloadCore

/// What the model reads: a fixed system prompt (cacheable, never changes per call) and one user
/// message with now, the date table, the compact list of current things and the transcript.
public enum Prompt {
    /// The fixed part, the same bytes on every call in one language (so it can be cached).
    public static func system(_ language: AppLanguage) -> String {
        base + "\n\nLANGUAGE: write say, the unclear question and its choices in \(language.promptName)." +
            (language == .turkish ? "" : " The examples above are Turkish; answer in \(language.promptName) with the same calm, plain voice.")
    }

    static let base = """
    You are the understanding step of Offload, a calm personal app. The user speaks rambling Turkish \
    (sometimes with English words) and the app holds what he said. You turn one transcript into \
    operations. The app's code checks and applies them, does all date math and splits work over days; \
    you never compute dates and never plan.

    INPUT (in the user message): now, a 14-day date table, the current things (one JSON per line, \
    with ids), and the transcript inside <transcript> tags.

    OUTPUT: one JSON object {"ops":[...]} that follows the schema. Every op has "op"; leave out every \
    field that was not said. Never send null except in edit, where null clears a field.

    OPERATIONS
    - add: a new thing. title (required), area, group, note, day, part or time, when_said, deadline, \
    deadline_time, deadline_said, hours, steps, minutes, kind. A class, appointment or meeting held by the world at a clock time is \
    kind fixed (with weekly for "her salı"); everything else is a thing.
    - edit: change fields of an existing id (title, area, group, note, deadline, deadline_time, deadline_said, minutes, hours).
    - close: he did it ("bitti", "tamam", "yaptım"). For a work, this closes today's share.
    - close_part: he did some of a work today ("bir saat baktım", "daha az yaptım"): amount in the work's unit.
    - not_today: "bugün değil", "bugün olmaz", "yarına kalsın" without a chosen day: the app picks.
    - move: to a day he chose (day, part or time, when_said). Not for works.
    - drop: "bırak", "vazgeçtim", "sil".
    - restore: "geri aç" on something closed.
    - close_work: "hepsi bitti" on a whole work.
    - say: the app's one line back, exactly once, always.
    - unclear: at most once, only when nothing usable was said or the target depends on the answer \
    (two things could match). With a question, give 2 to 4 short choices.

    RULES
    1. Filler, venting and thoughts that are not tasks produce no ops; still say one line ("Duydum.").
    2. Never invent days, times, hours, steps or deadlines that were not said.
    3. Dates: every date or time said goes in TWICE: his own words, copied exactly as said in any mix of \
    Turkish and English, in when_said or deadline_said ("haftaya salı", "Friday 5 pm", "ayın son günü"), \
    and the value copied from the table in day / time / part or deadline / deadline_time. The app's code \
    reads the words and its reading wins; your value is used only when the code does not know the words, \
    so send it even when unsure, and never leave out the words. "pazara kadar", "teslim", "deadline", "by" \
    is a deadline, not a day. A vague part of the day (sabah, öğlen, öğleden sonra, akşam, gece) sets part, never time.
    4. Title: short Turkish, a noun phrase or verb stem ("Fatura öde"). Details go to note. English words \
    stay as said ("lab report").
    5. A correction in the same breath ("yok cuma değil perşembe"): only the final version.
    6. Something already in the things: do not add it again; match existing things by meaning and use their ids.
    7. Areas: school (Okul), official (Resmi işler: bank, bills, forms), home (Ev), work (İş), \
    myself (Kendim: health, self-care, own errands), social (Sosyal: friends, family). Pick the closest.
    8. Repair a mis-heard word only when the context makes it certain.
    9. span: the exact words of the transcript each op came from.

    SAY: one short sentence about what you did or heard, in a calm, plain voice. No praise, no \
    exclamation marks, no guilt, no emoji, no questions in say, never the word "görev". \
    Examples: "Çamaşırları ekledim." "Proje için 20 saat ve cuma teslimi tuttum." "Bugünlük kaldırdım." \
    "Duş kapandı." "Duydum."
    """


    /// The things the model may refer to: open things, and things closed today (so "geri aç" works).
    public static func things(_ state: OffloadState, now: Now) -> [JSONValue] {
        state.things.filter { $0.state == .open || $0.closedOn == now.day }.map { compact($0, today: now.day) }
    }

    static func compact(_ t: Thing, today: Day) -> JSONValue {
        var o: [String: JSONValue] = ["id": .string(t.id.rawValue), "title": .string(t.title), "area": .string(t.area.rawValue)]
        if t.kind == .fixed { o["kind"] = .string("fixed") }
        if t.state != .open { o["state"] = .string(t.state.rawValue) }
        switch t.when {
        case .none: break
        case .day(let d, let p): o["day"] = .string(d.iso); if let p { o["part"] = .string(p.rawValue) }
        case .time(let d, let time): o["day"] = .string(d.iso); o["time"] = .string(time.hhmm)
        case .weekly(let w, let time): o["weekly"] = .string(w.rawValue); o["time"] = .string(time.hhmm)
        }
        if let d = t.deadline {
            o["deadline"] = .string(d.day.iso)
            if let time = d.time { o["deadline_time"] = .string(time.hhmm) }
        }
        if let g = t.group { o["group"] = .string(g) }
        if let w = t.work {
            var wo: [String: JSONValue] = ["unit": .string(w.unit.rawValue), "total": .number(w.total), "done": .number(w.done)]
            if let s = w.share(on: today) {
                wo["today"] = .number(s.amount)
                wo["today_status"] = .string(s.status.rawValue)
            }
            o["work"] = .object(wo)
        }
        return .object(o)
    }

    /// The user message of one call.
    public static func userMessage(transcript: String, state: OffloadState, now: Now, language: AppLanguage = .turkish) -> String {
        let dates = DateTables.table(for: language)
        let table = dates.dayTable(now).joined(separator: "\n")
        let lines = things(state, now: now).map { encodeLine($0) }
        let thingsText = lines.isEmpty ? "(yok)" : lines.joined(separator: "\n")
        return """
        now: \(dates.nowLine(now))

        dates:
        \(table)

        things:
        \(thingsText)

        <transcript>
        \(transcript)
        </transcript>
        """
    }

    /// One compact JSON line with sorted keys, so the same state always gives the same text.
    static func encodeLine(_ v: JSONValue) -> String {
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return (try? e.encode(v)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
    }
}

/// The date words the model copies from, keyed by language (`DateTables`): Turkish, English and mixed
/// tables come from the core's `DateWords`.
public protocol DateTable: Sendable {
    /// "Cumartesi 28 Kasım 2026, 12:40"
    func nowLine(_ now: Now) -> String
    /// The 14-day table, one day per line.
    func dayTable(_ now: Now) -> [String]
}

public struct TurkishDateTable: DateTable {
    static let weekdays = ["Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi", "Pazar"]
    static let months = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"]

    public init() {}

    public func nowLine(_ now: Now) -> String {
        "\(Self.weekdays[now.day.weekday.index]) \(now.day.day) \(Self.months[now.day.month - 1]) \(now.day.year), \(now.time.hhmm)"
    }

    public func dayTable(_ now: Now) -> [String] { TurkishDates.promptTable(now: now) }
}

/// The table for any date language the core reads (tr, en, mixed), from the core's own tables.
public struct LanguageDateTable: DateTable {
    public let language: DateLanguage
    static let englishWeekdays = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
    static let englishMonths = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

    public init(_ language: DateLanguage) { self.language = language }

    public func nowLine(_ now: Now) -> String {
        let en = "\(Self.englishWeekdays[now.day.weekday.index]) \(now.day.day) \(Self.englishMonths[now.day.month - 1]) \(now.day.year), \(now.time.hhmm)"
        switch language {
        case .turkish: return TurkishDateTable().nowLine(now)
        case .english: return en
        case .mixed: return TurkishDateTable().nowLine(now) + " / " + en
        }
    }

    public func dayTable(_ now: Now) -> [String] { TableDateResolver(language).promptTable(now: now, days: 14) }
}

public enum DateTables {
    /// The app's language picks the words of `say`, not the speech: he speaks Turkish (with English words)
    /// in either app language, so both use the Turkish table the prompt was tuned with.
    public static func table(for language: AppLanguage) -> any DateTable {
        switch language {
        case .turkish, .english: return TurkishDateTable()
        }
    }

    /// Keyed by the date language itself: tr, en, or mixed.
    public static func table(for language: DateLanguage) -> any DateTable { LanguageDateTable(language) }
}
