import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

// Seven fake days of a student's use (ROUTE E2), through the real Session, the real reducer and the
// agent with a scripted transport (no live calls). Every day ends with a save to disk and the next
// starts from a cold load of that file. After each day the invariants that make "it holds over days"
// true are checked (`checkHolds`).
//
// | Day            | What happens                                                                                         |
// |----------------|------------------------------------------------------------------------------------------------------|
// | 1 Mon 30 Nov   | 08:41 says six things: advisor tomorrow 11:00 (fixed), physics homework by Friday, a 6 hour term     |
// |                | project by Thursday (a work), groceries today, a scholarship form by Wednesday, a library book       |
// |                | (no day). 19:00 taps groceries done, 19:05 closes today's share of the project.                      |
// | 2 Tue 1 Dec    | 09:10 opens: the advisor's reminder is still ahead. 13:00 opens again after the advisor passed: no   |
// |                | reminder for it any more. 13:05 says "akşam 8'de annemi ara"; never done.                           |
// | 3 Wed 2 Dec    | Nothing. The app is not opened. The scholarship form's deadline passes untouched.                   |
// | 4 Thu 3 Dec    | 10:00 opens: the call to his mother from Tuesday is on today as a fact. The project's deadline is   |
// |                | today with hours left. 10:05 says the homework is done. 23:50 adds a run for tomorrow morning;      |
// |                | 23:59 moves the book to Saturday; the app stays open past midnight: at 00:00:30 "Geri al" is tapped |
// |                | (it must take nothing back), at 00:10 he adds a water bill due Monday. Saved at 00:15.              |
// | 5 Fri 4 Dec    | 09:30 opens: the project's deadline passed yesterday with hours left. 09:35 taps the run done.      |
// |                | 18:00 adds coffee with a friend on Saturday at 15:00 (fixed).                                       |
// | 6 Sat 5 Dec    | Loaded from a file in an older build's shape (no trace, no offers shown, no usage). 11:00 opens and |
// |                | taps the book done. 16:00 opens after the coffee passed.                                            |
// | 7 Sun 6 Dec    | 10:00 opens; touches nothing. Everything he said is still somewhere he can see.                     |

private let deny = ["gecik", "kaçır", "overdue", "late", "missed", "streak"]

/// A deny word as a word stem (Turkish) or a whole word (English).
private func denied(_ text: String) -> [String] {
    let lower = text.lowercased()
    return deny.filter { w in
        let pattern = ["gecik", "kaçır"].contains(w) ? w : "\\b\(w)\\b"
        return lower.range(of: pattern, options: .regularExpression) != nil
    }
}

private func tempStore() -> SnapshotStore {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("offload-week-\(UUID().uuidString)", isDirectory: true)
    return SnapshotStore(url: dir.appendingPathComponent("Offload").appendingPathComponent("snapshot.json"))
}

/// Where a thing is for him on `now`'s day. Empty means lost.
enum Place: String, Hashable { case today, comingDay, deadlines, works, waiting, closed, passedFixed }

func places(_ t: Thing, in s: OffloadState, now: Now) -> Set<Place> {
    let today = now.day
    var p = Set<Place>()
    if t.state != .open { if Views.history(s).contains(where: { $0.things.contains { $0.id == t.id } }) { p.insert(.closed) }; return p }
    if DayView.things(s, on: today, today: today).contains(where: { $0.id == t.id })
        || DayView.entries(s, on: today).contains(where: { $0.id == t.id }) { p.insert(.today) }
    for k in 1...60 {
        let d = today.adding(days: k)
        if DayView.things(s, on: d, today: today).contains(where: { $0.id == t.id }) || DayView.entries(s, on: d).contains(where: { $0.id == t.id }) {
            p.insert(.comingDay)
        }
    }
    if Views.deadlines(s).contains(where: { $0.id == t.id }) { p.insert(.deadlines) }
    if t.work != nil { p.insert(.works) }
    if Views.waiting(s).contains(where: { $0.id == t.id }) { p.insert(.waiting) }
    // A fixed entry is held by the world and passes; it stays on its own day's list.
    if t.kind == .fixed, let d = t.when.day, d < today, DayView.entries(s, on: d).contains(where: { $0.id == t.id }) { p.insert(.passedFixed) }
    return p
}

/// Property names of the model that could carry blame (a "late" flag, a count of misses, a streak).
private func blameNames(_ value: Any) -> [String] {
    var out: [String] = []
    func walk(_ v: Any) {
        for c in Mirror(reflecting: v).children {
            if let l = c.label?.lowercased(), ["late", "overdue", "miss", "streak", "behind", "fail", "gecik", "kacir"].contains(where: l.contains) {
                out.append(l)
            }
            walk(c.value)
        }
    }
    walk(value)
    return out
}

/// The invariants of one day. `sentToday` is every message text the model was sent that day.
func checkHolds(_ s: OffloadState, now: Now, said: [String], sentToday: [String], label: String) throws {
    // 1. Nothing he said is lost.
    for title in said {
        let t = try #require(s.things.first { $0.title == title }, "\(label): \(title) is gone")
        #expect(!places(t, in: s, now: now).isEmpty, "\(label): \(title) is nowhere he can see")
    }
    #expect(s.things.count == said.count, "\(label): something appeared that he did not say")
    // 2. Not done is a plain fact: no blame field exists, and nothing in the stored file reads as blame.
    #expect(blameNames(s).isEmpty, "\(label): \(blameNames(s))")
    let stored = String(decoding: try JSONEncoder.offload.encode(s), as: UTF8.self)
    #expect(denied(stored).isEmpty, "\(label): the stored state says \(denied(stored))")
    // 3. The reminder plan follows §74.
    let instant = try #require(Calendar.offload.date(now.day, now.time))
    let plan = ReminderPlan.plan(s, now: now)
    #expect(plan.allSatisfy { $0.fireDate > instant }, "\(label): a reminder for a time that passed")
    #expect(plan.count <= ReminderPlan.limit)
    #expect(Dictionary(grouping: plan, by: \.day).values.allSatisfy { $0.count <= ReminderPlan.perDay }, "\(label): more than four on a day")
    for p in plan where p.kind != .morning {
        for id in p.things {
            let t = try #require(s[id])
            #expect(t.state == .open && t.work == nil, "\(label): a reminder for \(t.title), closed or a work")
            guard case .time(let d, let c) = t.when else { Issue.record("\(label): a reminder for \(t.title), which has no hour"); continue }
            #expect(d > now.day || d == now.day && c > now.time, "\(label): a second reminder for \(t.title), whose time passed")
        }
    }
    let ids = plan.flatMap { p in p.things.map { "\(p.kind == .morning ? "m" : "t")-\($0)-\(p.day)" } }
    #expect(Set(ids).count == ids.count, "\(label): one thing twice on a day")
    // 4. The view the model reads, and every message it was sent, holds no blame word.
    let view = AgentView.render(s, now: now).joined(separator: "\n")
    #expect(denied(view).isEmpty, "\(label): the view says \(denied(view))")
    for m in sentToday { #expect(denied(m).isEmpty, "\(label): the model was sent \(denied(m))") }
}

/// The week's driver: one Rig whose Session is rebuilt from disk every morning.
private struct Week {
    var rig = Rig()
    let store = tempStore()
    var said: [String] = []
    var sentBefore = 0

    /// A cold start from the file on disk; ids and things are unchanged by the round trip.
    mutating func load(_ label: String) throws {
        let before = rig.session.state
        guard case .loaded(let snap) = store.load() else { Issue.record("\(label): the file did not load"); return }
        #expect(snap.state == before, "\(label): the reload changed his things")
        #expect(snap.state.things.map(\.id) == before.things.map(\.id), "\(label): ids moved")
        rig.session = Session(snap)
        #expect(!rig.session.canUndo, "\(label): undo survived a reload")
    }

    mutating func save() throws { try store.save(rig.session.snapshot) }

    mutating func at(_ d: String, _ t: String) { rig.clock = date(d, t) }

    mutating func say(_ words: String, _ script: [JSONValue], adds: [String] = []) async {
        rig.transport.add([script])
        await rig.say(words)
        said += adds
    }

    /// The day's own checks, then the messages it sent are counted as seen.
    mutating func check(_ label: String, now n: Now) throws {
        let all = rig.transport.seen.indices.map { rig.transport.sent($0) }
        try checkHolds(rig.session.state, now: n, said: said, sentToday: Array(all.dropFirst(sentBefore)), label: label)
        sentBefore = all.count
    }

    func id(_ title: String) -> ThingID { rig.thing(title)!.id }
}

@Test func aWeekOfUseHoldsEveryDay() async throws {
    var w = Week()

    // Day 1, Monday.
    w.at("2026-11-30", "08:40")
    await w.rig.send(.appeared)
    w.at("2026-11-30", "08:41")
    await w.say("yarın 11'de danışmanla görüşmem var, cumaya kadar fizik ödevi, perşembeye kadar dönem projesine 6 saat çalışmam lazım, bugün markete gideceğim, çarşambaya kadar burs formu, bir de kütüphane kitabını iade etmem lazım", [
        use("add", #"{"title":"Danışman görüşmesi","kind":"fixed","area":"school","day":"2026-12-01","time":"11:00","when_said":"yarın 11'de"}"#),
        use("add", #"{"title":"Fizik ödevi","area":"school","deadline":"2026-12-04","deadline_said":"cumaya kadar"}"#),
        use("add", #"{"title":"Dönem projesi","area":"school","hours":6,"deadline":"2026-12-03","deadline_said":"perşembeye kadar"}"#),
        use("add", #"{"title":"Market","area":"home","day":"2026-11-30","when_said":"bugün"}"#),
        use("add", #"{"title":"Burs formu","area":"official","deadline":"2026-12-02","deadline_said":"çarşambaya kadar"}"#),
        use("add", #"{"title":"Kitabı iade et","area":"official"}"#),
        use("say", #"{"text":"Altısı da yerinde."}"#),
    ], adds: ["Danışman görüşmesi", "Fizik ödevi", "Dönem projesi", "Market", "Burs formu", "Kitabı iade et"])
    #expect(w.rig.session.state.things.count == 6, "every add applied")
    #expect(w.rig.thing("Danışman görüşmesi")?.when == .time(day("2026-12-01"), time("11:00")))
    let project = w.id("Dönem projesi")
    #expect(w.rig.session.state[project]?.work?.share(on: day("2026-11-30")) != nil, "the work is planned from today")
    w.at("2026-11-30", "19:00")
    #expect(w.rig.session.handle(.choose(w.id("Market"), .close(w.id("Market"))), at: w.rig.clock) == [.persist])
    w.at("2026-11-30", "19:05")
    #expect(w.rig.session.handle(.choose(project, .close(project)), at: w.rig.clock) == [.persist])
    try w.check("Mon", now: now("2026-11-30", "19:05"))
    try w.save()

    // Day 2, Tuesday.
    try w.load("Tue")
    w.at("2026-12-01", "09:10")
    await w.rig.send(.appeared)
    let advisor = w.id("Danışman görüşmesi")
    let morning = ReminderPlan.plan(w.rig.session.state, now: now("2026-12-01", "09:10"))
    #expect(morning.contains { $0.things == [advisor] && $0.kind == .before && $0.time == time("10:30") }, "the advisor's reminder is still ahead")
    try w.check("Tue morning", now: now("2026-12-01", "09:10"))
    w.at("2026-12-01", "13:00")
    await w.rig.send(.appeared)
    #expect(!ReminderPlan.plan(w.rig.session.state, now: now("2026-12-01", "13:00")).contains { $0.things.contains(advisor) },
            "no second reminder for an entry that passed")
    w.at("2026-12-01", "13:05")
    await w.say("akşam 8'de annemi aramam lazım", [
        use("add", #"{"title":"Annemi ara","area":"social","day":"2026-12-01","time":"20:00","when_said":"akşam 8'de"}"#),
        use("say", #"{"text":"Annemi arama akşam 20:00'de."}"#),
    ], adds: ["Annemi ara"])
    let mother = w.id("Annemi ara")
    #expect(ReminderPlan.plan(w.rig.session.state, now: now("2026-12-01", "13:05")).contains { $0.things == [mother] && $0.kind == .atHour })
    try w.check("Tue", now: now("2026-12-01", "21:00"))
    try w.save()

    // Day 3, Wednesday: nothing. The file is read and written back as it is.
    try w.load("Wed")
    try w.check("Wed", now: now("2026-12-02", "21:00"))
    try w.save()

    // Day 4, Thursday.
    try w.load("Thu")
    w.at("2026-12-03", "10:00")
    await w.rig.send(.appeared)
    if case .proposal = w.rig.session.phase { _ = w.rig.session.handle(.dismiss, at: w.rig.clock) }
    let thu = now("2026-12-03", "10:00")
    let call = try #require(w.rig.session.state[mother])
    #expect(DayView.things(w.rig.session.state, on: thu.day, today: thu.day).contains { $0.id == mother }, "Tuesday's call is on today")
    #expect(call.when == .time(day("2026-12-01"), time("20:00")) && call.state == .open, "carried as it was said, nothing added to it")
    #expect(AgentView.reason(call, today: thu.day) == "set for 2026-12-01 20:00, which passed; carried to today; its day is still 2026-12-01 until it is moved")
    #expect(!ReminderPlan.plan(w.rig.session.state, now: thu).contains { $0.things.contains(mother) }, "no reminder for a time that passed")
    w.at("2026-12-03", "10:05")
    await w.say("fizik ödevini bitirdim", [use("close", #"{"id":"\#(w.id("Fizik ödevi"))"}"#), use("say", #"{"text":"Fizik ödevi kapandı."}"#)])
    #expect(w.rig.thing("Fizik ödevi")?.state == .done)
    try w.check("Thu morning", now: now("2026-12-03", "10:05"))
    w.at("2026-12-03", "23:50")
    await w.say("yarın sabah koşuya çıkacağım", [
        use("add", #"{"title":"Koşu","area":"myself","day":"2026-12-04","part":"morning","when_said":"yarın sabah"}"#),
        use("say", #"{"text":"Koşu yarın sabaha yazıldı."}"#),
    ], adds: ["Koşu"])
    #expect(w.rig.thing("Koşu")?.when == .day(day("2026-12-04"), part: .morning))
    w.at("2026-12-03", "23:59")
    let book = w.id("Kitabı iade et")
    await w.say("kitabı cumartesi iade ederim", [
        use("move", #"{"id":"\#(book)","day":"2026-12-05","when_said":"cumartesi"}"#),
        use("say", #"{"text":"Kitap cumartesiye geçti."}"#),
    ])
    #expect(w.rig.session.state[book]?.schedule == .day(day("2026-12-05"), part: nil))
    // Midnight passes with the app open: "Geri al" on the new day takes nothing back.
    w.at("2026-12-04", "00:00")
    w.rig.clock = w.rig.clock.addingTimeInterval(30)
    let beforeUndo = w.rig.session.state
    _ = w.rig.session.handle(.undo, at: w.rig.clock)
    #expect(w.rig.session.state == beforeUndo, "an undo never reaches into the day before")
    w.at("2026-12-04", "00:10")
    await w.say("su faturasını pazartesiye kadar ödemem lazım", [
        use("add", #"{"title":"Su faturası","area":"official","deadline":"2026-12-07","deadline_said":"pazartesiye kadar"}"#),
        use("say", #"{"text":"Su faturası pazartesiye kadar."}"#),
    ], adds: ["Su faturası"])
    let afterMidnight = w.rig.transport.sent(w.rig.transport.seen.count - 1)
    #expect(afterMidnight.contains("TODAY 2026-12-04"), "after midnight the view is the new day's")
    #expect(w.rig.thing("Su faturası")?.deadline == Deadline(day: day("2026-12-07")))
    try w.check("Thu night", now: now("2026-12-04", "00:15"))
    w.at("2026-12-04", "00:15")
    try w.save()

    // Day 5, Friday.
    try w.load("Fri")
    w.at("2026-12-04", "09:30")
    await w.rig.send(.appeared)
    if case .proposal = w.rig.session.phase { _ = w.rig.session.handle(.dismiss, at: w.rig.clock) }
    let fri = now("2026-12-04", "09:30")
    let proj = try #require(w.rig.session.state[project])
    #expect(proj.state == .open && proj.deadline == Deadline(day: day("2026-12-03")), "the passed deadline is kept as said")
    #expect(Views.deadlineFact(proj.deadline!, now: fri) == .passed(daysAgo: 1))
    #expect(proj.work!.remaining > 0, "hours left are a plain amount")
    w.at("2026-12-04", "09:35")
    let run = w.id("Koşu")
    #expect(w.rig.session.handle(.choose(run, .close(run)), at: w.rig.clock) == [.persist])
    w.at("2026-12-04", "18:00")
    await w.say("yarın saat 3'te Ece'yle kahve içeceğiz", [
        use("add", #"{"title":"Ece'yle kahve","kind":"fixed","area":"social","day":"2026-12-05","time":"15:00","when_said":"yarın saat 3'te"}"#),
        use("say", #"{"text":"Kahve yarın 15:00'te."}"#),
    ], adds: ["Ece'yle kahve"])
    #expect(w.rig.thing("Ece'yle kahve")?.when == .time(day("2026-12-05"), time("15:00")))
    try w.check("Fri", now: now("2026-12-04", "18:00"))
    try w.save()

    // Day 6, Saturday: the file is rewritten in an older build's shape first.
    let data = try Data(contentsOf: w.store.url)
    guard case .object(var o)? = JSONValue.parse(data) else { Issue.record("not an object"); return }
    o["trace"] = nil; o["shownOffers"] = nil; o["usage"] = nil
    try JSONEncoder.offload.encode(JSONValue.object(o)).write(to: w.store.url)
    try w.load("Sat")
    w.at("2026-12-05", "11:00")
    await w.rig.send(.appeared)
    if case .proposal = w.rig.session.phase { _ = w.rig.session.handle(.dismiss, at: w.rig.clock) }
    #expect(DayView.things(w.rig.session.state, on: day("2026-12-05"), today: day("2026-12-05")).contains { $0.id == book })
    #expect(w.rig.session.handle(.choose(book, .close(book)), at: w.rig.clock) == [.persist])
    w.at("2026-12-05", "16:00")
    await w.rig.send(.appeared)
    let coffee = w.id("Ece'yle kahve")
    #expect(!ReminderPlan.plan(w.rig.session.state, now: now("2026-12-05", "16:00")).contains { $0.things.contains(coffee) })
    try w.check("Sat", now: now("2026-12-05", "16:00"))
    try w.save()

    // Day 7, Sunday: he only looks.
    try w.load("Sun")
    w.at("2026-12-06", "10:00")
    await w.rig.send(.appeared)
    let sun = now("2026-12-06", "10:00")
    try w.check("Sun", now: sun)
    let s = w.rig.session.state
    var where_: [String: Set<Place>] = [:]
    for t in s.things { where_[t.title] = places(t, in: s, now: sun) }
    #expect(where_["Market"] == [.closed] && where_["Fizik ödevi"] == [.closed] && where_["Koşu"] == [.closed] && where_["Kitabı iade et"] == [.closed])
    #expect(where_["Annemi ara"] == [.today], "five days on, still on today as a fact")
    #expect(where_["Burs formu"] == [.today, .deadlines])
    #expect(where_["Dönem projesi"]?.contains(.works) == true && where_["Dönem projesi"]?.contains(.deadlines) == true)
    #expect(where_["Su faturası"] == [.comingDay, .deadlines])
    #expect(where_["Danışman görüşmesi"] == [.passedFixed] && where_["Ece'yle kahve"] == [.passedFixed])
    #expect(w.rig.transport.seen.count == 7, "seven turns, one call each, no live calls")
}

/// An undo is for the moment after a placing; that moment never crosses midnight with the app open.
@Test func undoNeverCrossesMidnight() async throws {
    var rig = Rig(at: date("2026-12-03", "23:59"), script: [[
        use("add", #"{"title":"Koşu","area":"myself","day":"2026-12-04","part":"morning","when_said":"yarın sabah"}"#),
        use("say", #"{"text":"Koşu yarın sabaha yazıldı."}"#),
    ]])
    await rig.say("yarın sabah koşuya çıkacağım")
    #expect(rig.session.canUndo && rig.session.state.things.count == 1)
    // 00:00:30 the next day, well inside the undo window.
    rig.clock = date("2026-12-04", "00:00").addingTimeInterval(30)
    #expect(rig.session.handle(.undo, at: rig.clock).isEmpty, "nothing is taken back on the new day")
    #expect(rig.session.state.things.count == 1 && !rig.session.canUndo)
}

/// Found by the seven-day run: a work's shares on passed days keep the status "open" in the stored data.
/// The `thing` tool lists only today's and coming shares with the plain totals (done, left, deadline), so
/// the model has nothing to count as missed days. Stored data and his screen are unchanged.
@Test func aWorksPassedDaysDoNotReadAsMisses() throws {
    let mon = now("2026-11-30", "08:41"), wed = now("2026-12-02", "09:30")
    let added = Reducer.reduce(OffloadState(), [Op(.add(NewThing(title: "Dönem projesi", area: .school,
                                                                  deadline: Deadline(day: day("2026-12-04")), hours: 6)))], now: mon)
    let s = Reducer.settle(added.state, now: wed)
    let t = try #require(s.things.first)
    #expect(t.work!.shares.contains { $0.day < wed.day && $0.status == .open }, "stored data is unchanged")
    let detail = AgentView.detail(t, now: wed)
    guard case .object(let o)? = JSONValue.parse(Data(detail.utf8)), case .array(let shares)? = o["shares"],
          case .object(let work)? = o["work"] else { Issue.record("shape: \(detail)"); return }
    let days = shares.compactMap { s -> String? in if case .object(let x) = s, case .string(let d)? = x["day"] { return d } else { return nil } }
    #expect(!days.isEmpty && days.allSatisfy { $0 >= wed.day.iso }, "only today's and coming shares: \(days)")
    #expect(!detail.contains("2026-11-30") && !detail.contains("2026-12-01"))
    #expect(work["done"] == .number(0) && work["left"] == .number(6) && work["total"] == .number(6) && o["deadline"] == .string("2026-12-04"))
}
