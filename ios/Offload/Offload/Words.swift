import Foundation
import OffloadCore
import OffloadKit

/// Turns the kit's structured lines into words: every string from Localizable.xcstrings
/// (Turkish is the development language, English the second), every date, time and number through
/// Foundation's formatters with the current locale. Interpolated values are always Strings (%@).
enum Words {
    static var calendar: Calendar {
        var c = Calendar.offload
        c.locale = .current
        return c
    }

    // MARK: Formatting

    /// A length: "3 saat" / "45 dk" (short: "2 sa"); halves as "1,5 saat".
    /// `whole`: free stretches count whole hours ("2 sa boş" for 2 h 40 min, as the prototype).
    static func length(minutes m: Int, short: Bool = false, whole: Bool = false) -> String {
        if m < 60 { return String(localized: "length.minutes \(number(Double(m)))") }
        let h = number(whole ? Double(m / 60) : (Double(m) / 30).rounded() / 2)
        return short ? String(localized: "length.hoursShort \(h)") : String(localized: "length.hours \(h)")
    }

    static func time(_ t: ClockTime, on day: Day) -> String {
        guard let d = calendar.date(day, t) else { return t.hhmm }
        return d.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: textLocale, timeZone: calendar.timeZone))
    }

    static func dateLine(_ now: Now) -> String {
        guard let d = calendar.date(now.day) else { return now.day.iso }
        // The header's own order ("Cumartesi, 28 Kasım"), not the locale's default date order.
        let f = DateFormatter()
        f.calendar = calendar; f.timeZone = calendar.timeZone; f.locale = textLocale   // 5.3: the app's language
        f.dateFormat = String(localized: "date.header.format")
        return f.string(from: d)
    }

    static func dayMonth(_ day: Day) -> String {
        guard let d = calendar.date(day) else { return day.iso }
        return d.formatted(Date.FormatStyle(locale: textLocale, timeZone: calendar.timeZone).day().month(.wide))
    }

    static func weekday(_ day: Day) -> String {
        guard let d = calendar.date(day) else { return day.iso }
        return d.formatted(Date.FormatStyle(locale: textLocale, timeZone: calendar.timeZone).weekday(.wide))
    }

    static func weekday(_ w: Weekday, near now: Now) -> String {
        weekday(now.day.adding(days: (w.index - now.day.weekday.index + 7) % 7))
    }

    static func number(_ x: Double) -> String { x.formatted(.number.locale(textLocale)) }

    static func amount(_ a: Double, _ unit: WorkUnit) -> String {
        switch unit {
        case .hours: return Measurement(value: a, unit: UnitDuration.hours).formatted(.measurement(width: .wide).locale(textLocale))
        case .steps: return a == a.rounded() ? String(localized: "unit.steps \(Int(a))") : number(a)
        }
    }

    static func cost(_ usd: Double) -> String {
        usd.formatted(.currency(code: "USD").precision(.fractionLength(2...4)))
    }

    /// The language the app's words are shown in (not the region): upper case follows it, so English words never get
    /// the Turkish dotted İ ("FRİ") and Turkish words keep it.
    static let textLocale = Locale(identifier: Bundle.main.preferredLocalizations.first ?? "tr")

    /// First letter in upper case, for sentences that start with a filled-in word.
    static func sentence(_ s: String) -> String {
        guard let f = s.first else { return s }
        return String(f).uppercased(with: textLocale) + s.dropFirst()
    }

    // MARK: Areas and parts of the day

    /// The area word on a row or a card, in the app's language (Tokens.areaName holds the Turkish only).
    static func area(_ k: Tokens.AreaKey) -> String {
        switch k {
        case .ev: return area(.home)
        case .`is`: return area(.work)
        case .kendim: return area(.myself)
        case .okul: return area(.school)
        case .resmi: return area(.official)
        case .sosyal: return area(.social)
        }
    }

    static func area(_ a: Area) -> String {
        switch a {
        case .school: return String(localized: "area.school")
        case .official: return String(localized: "area.official")
        case .home: return String(localized: "area.home")
        case .work: return String(localized: "area.work")
        case .myself: return String(localized: "area.myself")
        case .social: return String(localized: "area.social")
        }
    }

    static func part(_ p: PartOfDay) -> String {
        switch p {
        case .morning: return String(localized: "part.morning")
        case .noon: return String(localized: "part.noon")
        case .afternoon: return String(localized: "part.afternoon")
        case .evening: return String(localized: "part.evening")
        case .night: return String(localized: "part.night")
        }
    }

    /// "bu akşam" / "this evening", "yarın akşam" / "tomorrow evening".
    static func when(_ p: PartOfDay, tomorrow: Bool) -> String {
        switch (p, tomorrow) {
        case (.morning, false): return String(localized: "part.this.morning")
        case (.noon, false): return String(localized: "part.this.noon")
        case (.afternoon, false): return String(localized: "part.this.afternoon")
        case (.evening, false): return String(localized: "part.this.evening")
        case (.night, false): return String(localized: "part.this.night")
        case (.morning, true): return String(localized: "part.tomorrow.morning")
        case (.noon, true): return String(localized: "part.tomorrow.noon")
        case (.afternoon, true): return String(localized: "part.tomorrow.afternoon")
        case (.evening, true): return String(localized: "part.tomorrow.evening")
        case (.night, true): return String(localized: "part.tomorrow.night")
        }
    }

    // MARK: Home

    static func header(_ h: Home.HeaderLine) -> String {
        let t = h.tomorrow
        switch h.header {
        case .deadline(let title, let part):
            let when = part.map { Words.when($0, tomorrow: t) } ?? (t ? String(localized: "when.tomorrow") : String(localized: "when.today"))
            if let title { return sentence(String(localized: "header.deadline \(title) \(when)")) }
            return sentence(String(localized: "header.deadline.untitled \(when)"))
        case .overlap(let p): return sentence(String(localized: "header.overlap \(part(p))"))
        case .open: return t ? String(localized: "header.open.tomorrow") : String(localized: "header.open.today")
        case .light: return t ? String(localized: "header.light.tomorrow") : String(localized: "header.light.today")
        case .fits: return t ? String(localized: "header.fits.tomorrow") : String(localized: "header.fits.today")
        case .full: return t ? String(localized: "header.full.tomorrow") : String(localized: "header.full.today")
        case .tooMuch: return t ? String(localized: "header.tooMuch.tomorrow") : String(localized: "header.tooMuch.today")
        }
    }

    static func dayLine(_ entries: [DayEntry], on day: Day) -> String {
        guard !entries.isEmpty else { return String(localized: "dayline.empty") }
        let items = entries.map { "\(time($0.start, on: day)) \($0.title)" }
        return items.formatted(.list(type: .and).locale(textLocale)) + "."
    }

    static func detail(_ parts: [Home.Detail], now: Now) -> String {
        parts.map { d -> String in
            switch d {
            case .area(let a): return area(a)
            case .shareToday(let a, let u): return String(localized: "detail.shareToday \(amount(a, u))")
            case .shareDone: return String(localized: "detail.shareDone")
            case .time(let t): return time(t, on: now.day)
            case .part(let p): return part(p)
            case .deadline(let dl, let fact): return deadline(dl, fact, now: now)
            case .passed(let d, let offset, let t, let p): return passed(d, offset: offset, time: t, part: p)
            case .done: return String(localized: "detail.done")
            case .dropped: return String(localized: "detail.dropped")
            }
        }.joined(separator: " · ")
    }

    /// When a time or part of day that passed on an earlier day was, as a plain fact (decision log §69): "dün 15:00",
    /// "dün akşam"; two to six days back the weekday ("cumartesi 15:00"), older the date ("26 Kasım 15:00").
    static func passed(_ d: Day, offset: Int, time t: ClockTime?, part p: PartOfDay?) -> String {
        let day: String
        switch offset {
        case -1: day = String(localized: "day.yesterday").lowercased(with: textLocale)   // the key starts a line elsewhere
        case -6 ... -2: day = textLocale.language.languageCode == .turkish ? weekday(d).lowercased(with: textLocale) : weekday(d)
        default: day = dayMonth(d)
        }
        if let t { return day + " " + time(t, on: d) }
        if let p { return day + " " + part(p) }
        return day
    }

    /// A deadline as a plain fact, never as lateness.
    static func deadline(_ d: Deadline, _ fact: DeadlineFact, now: Now) -> String {
        var s: String
        switch fact {
        case .daysLeft(0): s = String(localized: "deadline.today")
        case .daysLeft(1): s = String(localized: "deadline.tomorrow")
        case .daysLeft(let n): s = String(localized: "deadline.days \(weekday(d.day)) \(number(Double(n)))")
        case .passed: return String(localized: "deadline.passed \(dayMonth(d.day))")
        }
        if let t = d.time { s += " · " + time(t, on: d.day) }
        return s
    }

    // MARK: Pop

    /// "today" and "tomorrow" in lower case for the middle of a sentence; a weekday keeps its capital.
    static func lowerDay(_ day: String, _ offset: Int) -> String { offset <= 1 ? day.lowercased(with: textLocale) : day }

    static func relativeDay(_ d: Day, offset: Int) -> String {
        switch offset {
        case 0: return String(localized: "day.today")
        case 1: return String(localized: "day.tomorrow")
        default: return weekday(d) + " " + dayMonth(d)
        }
    }

    static func choice(_ k: Home.ChoiceKind) -> String {
        switch k {
        case .done: return String(localized: "choice.done")
        case .notToday: return String(localized: "choice.notToday")
        case .toToday: return String(localized: "choice.toToday")
        case .shareToday: return String(localized: "choice.shareToday")
        case .newDate: return String(localized: "choice.newDate")
        case .undated: return String(localized: "choice.undated")
        case .drop: return String(localized: "choice.drop")
        case .less: return String(localized: "choice.less")
        case .more: return String(localized: "choice.more")
        case .whole: return String(localized: "choice.whole")
        case .allDone: return String(localized: "choice.allDone")
        case .restore: return String(localized: "choice.restore")
        case .tomorrow: return String(localized: "choice.tomorrow")
        case .pickDay: return String(localized: "choice.pickDay")
        case .later: return String(localized: "choice.later")
        case .day(let d, let offset): return offset == 1 ? String(localized: "day.tomorrow") : weekday(d)
        case .amount(let a, let unit):
            if unit == .hours && a == 0.5 { return String(localized: "choice.halfHour") }
            return amount(a, unit)   // plural with its unit ("1 hour", "2 steps")
        }
    }

    /// One part of the pop sentence (the facts once, then the request).
    static func say(_ s: Home.Say, now: Now) -> String {
        switch s {
        case .note(let n): return n
        case .undated: return String(localized: "say.undated")
        case .holding(let d, let offset):   // the day starts the Turkish line and sits mid-line in English
            let day = relativeDay(d, offset: offset)
            return String(localized: "say.holding \(textLocale.language.languageCode == .turkish ? day : lowerDay(day, offset))")
        case .lastHour(let t): return String(localized: "say.lastHour \(time(t, on: now.day))")
        case .deadlinePassed: return String(localized: "say.deadlinePassed")
        case .freeUntil(let t): return String(localized: "say.freeUntil \(time(t, on: now.day))")
        case .noShareToday: return String(localized: "say.noShareToday")
        case .nextShare(let d, let offset, let a, let u): return String(localized: "say.nextShare \(lowerDay(relativeDay(d, offset: offset), offset)) \(amount(a, u))")
        case .shareClosed: return String(localized: "say.shareClosed")
        case .closed: return String(localized: "say.closed")
        case .dropped: return String(localized: "say.dropped")
        case .passed(let d, let offset, let t, let p): return sentence(passed(d, offset: offset, time: t, part: p)) + "."
        case .closeIfDone: return String(localized: "say.closeIfDone")
        case .closeWhenDone: return String(localized: "say.closeWhenDone")
        case .bringToday: return String(localized: "say.bringToday")
        case .bringForward: return String(localized: "say.bringForward")
        case .newDate: return String(localized: "say.newDate")
        case .reopen: return String(localized: "say.reopen")
        case .allDone: return String(localized: "say.allDone")
        case .shareToday: return String(localized: "say.shareToday")
        }
    }

    // MARK: Date questions

    /// One candidate as a choice: "Salı 1 Aralık", "yarın, 19:00", "bugün akşam".
    static func moment(_ m: Moment, now: Now) -> String {
        let day = relativeDay(m.day, offset: now.day.days(until: m.day))
        if let t = m.time { return day + ", " + time(t, on: m.day) }
        if let p = m.part { return day + " " + part(p) }
        return day
    }

    // MARK: The bot's line

    static func bot(_ line: BotLine) -> String {
        switch line {
        case .said(let s): return s
        case .placed(let p): return placed(p)
        case .failure(let f): return failure(f)
        case .unclear(let q): return q ?? String(localized: "bot.unclear")
        case .undone: return String(localized: "bot.undone")
        case .nothingHeard: return String(localized: "bot.nothingHeard")
        }
    }

    static func placed(_ p: PlacedSummary) -> String {
        switch p {
        case .heard: return String(localized: "placed.heard")
        case .addedOne: return String(localized: "placed.addedOne")
        case .addedMany(let n): return String(localized: "placed.addedMany \(number(Double(n)))")
        case .changed: return String(localized: "placed.changed")
        case .closed: return String(localized: "placed.closed")
        case .partLogged: return String(localized: "placed.partLogged")
        case .notToday: return String(localized: "placed.notToday")
        case .moved: return String(localized: "placed.moved")
        case .dropped: return String(localized: "placed.dropped")
        case .restored: return String(localized: "placed.restored")
        case .many: return String(localized: "placed.many")
        }
    }

    /// An ask's one line (§91).
    static func ask(_ line: AskLine) -> String {
        switch line {
        case .stillHere(let title, let time): return String(localized: "ask.stillHere \(title) \(time.hhmm)")
        case .tomorrowDoesNotFit(let moving): return String(localized: "ask.tomorrowFull \(moving)")
        }
    }

    /// An ask's buttons.
    static func askAction(_ a: AskAction) -> String {
        switch a {
        case .tomorrow: return String(localized: "ask.action.tomorrow")
        case .close: return String(localized: "reminder.close")
        case .move: return String(localized: "ask.action.move")
        case .leave: return String(localized: "ask.leave")
        }
    }

    /// The line at the next open about an answer given from a notification.
    static func askNotice(_ n: AskNotice) -> String {
        switch n.result {
        case .closed: return String(localized: "ask.notice.closed \(n.title)")
        case .moved: return String(localized: "ask.notice.moved \(n.title)")
        case .stale: return String(localized: "ask.notice.stale \(n.title)")
        }
    }

    /// A reminder's one line (§74): times as "19:00" in both languages; never a count.
    static func reminder(_ line: ReminderLine) -> String {
        switch line {
        case .before(let t, let title, let m):
            switch m {
            case 30: return String(localized: "reminder.before30 \(t.hhmm) \(title)")
            case 15: return String(localized: "reminder.before15 \(t.hhmm) \(title)")
            case 60: return String(localized: "reminder.before60 \(t.hhmm) \(title)")
            default: return String(localized: "reminder.before \(t.hhmm) \(title) \(m)")
            }
        case .now(let title): return String(localized: "reminder.now \(title)")
        case .merged(let items):
            return items.map { String(localized: "reminder.item \($0.time.hhmm) \($0.title)") }.joined(separator: ", ") + "."
        case .morning(let dues):
            return dues.map { d in
                switch (d.tomorrow, d.time) {
                case (false, nil): return String(localized: "reminder.today \(d.title)")
                case (false, let t?): return String(localized: "reminder.todayAt \(d.title) \(t.hhmm)")
                case (true, nil): return String(localized: "reminder.tomorrow \(d.title)")
                case (true, let t?): return String(localized: "reminder.tomorrowAt \(d.title) \(t.hhmm)")
                }
            }.joined(separator: " ")
        case .again(let title): return String(localized: "reminder.again \(title)")
        }
    }

    static func failure(_ f: InterpretFailure) -> String {
        switch f {
        case .offline: return String(localized: "failure.offline")
        case .timeout: return String(localized: "failure.timeout")
        case .noKey: return String(localized: "failure.noKey")
        case .keyRejected: return String(localized: "failure.keyRejected")
        case .spendLimit: return String(localized: "failure.spendLimit")
        case .rateLimited, .overloaded, .server: return String(localized: "failure.busy")
        case .refusal: return String(localized: "failure.refusal")
        case .truncated, .malformed: return String(localized: "failure.unclear")
        case .badRequest: return String(localized: "failure.badRequest")
        }
    }

    static func speech(_ f: SpeechFailure) -> String {
        switch f {
        case .microphoneDenied: return String(localized: "speech.micDenied")
        case .recognitionDenied: return String(localized: "speech.recognitionDenied")
        case .turkishUnsupported: return String(localized: "speech.turkishUnsupported")
        case .unavailable: return String(localized: "speech.unavailable")
        }
    }

    static func check(_ c: KeyCheck) -> String {
        switch c {
        case .valid: return String(localized: "check.valid")
        case .failed(.keyRejected): return String(localized: "check.rejected")
        case .failed(.noKey): return String(localized: "settings.key.missing")
        case .failed(.offline), .failed(.timeout): return String(localized: "check.offline")
        case .failed: return String(localized: "check.other")
        }
    }
}
