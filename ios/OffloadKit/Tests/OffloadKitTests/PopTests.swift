import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

// The pop's menus and sentence against the frozen prototype's own (design/fixtures/prototype.json: `pops` per fixture
// entry, `states[id].pop` per golden; written by design/fixtures.js from core.js menuFor / talkOf), on the Gallery's
// fake day at the goldens' now. Compared as the Turkish he sees: the labels and words below are the prototype's, the
// same text the app's String Catalog holds for each kind.

private let fixturesDir = repoRoot.appendingPathComponent("design/fixtures")
private func load<T: Decodable>(_ type: T.Type, _ name: String) throws -> T {
    try JSONDecoder().decode(T.self, from: try Data(contentsOf: fixturesDir.appendingPathComponent(name)))
}

private struct ProtoChoice: Decodable { var id: String; var label: String; var next: [ProtoChoice]? }
private struct ProtoPop: Decodable { var thing: String; var menu: [ProtoChoice]; var talk: [String] }
private struct ProtoStateSays: Decodable { var pop: ProtoPop? }
private struct ProtoFile: Decodable { var pops: [String: [String: ProtoPop]]; var states: [String: ProtoStateSays] }
private struct StateSpec: Decodable { var fixture: String; var ops: [Op] }
private struct StatesFile: Decodable { var states: [String: StateSpec] }
private struct DisplayThing: Decodable { var why: String?; var line: String? }
private struct DisplayFile: Decodable { var light: [String: DisplayThing]; var packed: [String: DisplayThing] }

private let clock = now("2026-11-28", "14:20")
private let at = date("2026-11-28", "14:20")
private let proto = try! load(ProtoFile.self, "prototype.json")
private let display = try! load(DisplayFile.self, "display.json")
private func fixture(_ name: String) throws -> OffloadState { try load(OffloadState.self, name + ".json") }

// MARK: Turkish, as the prototype writes it

private let weekdays: [Weekday: String] = [.mon: "Pazartesi", .tue: "Salı", .wed: "Çarşamba", .thu: "Perşembe", .fri: "Cuma", .sat: "Cumartesi", .sun: "Pazar"]
private func dayName(_ d: Day, _ offset: Int) -> String { offset == 1 ? "Yarın" : weekdays[d.weekday]! }
private func number(_ x: Double) -> String { x == x.rounded() ? String(Int(x)) : String(x).replacingOccurrences(of: ".", with: ",") }
private func amount(_ a: Double, _ u: WorkUnit) -> String {
    u == .steps ? "\(number(a)) adım" : a == 0.5 ? "yarım saat" : "\(number(a)) saat"
}
private func cap(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }

private func label(_ k: Home.ChoiceKind) -> String {
    switch k {
    case .done: return "Bitti"
    case .notToday: return "Bugün değil"
    case .toToday: return "Bugüne al"
    case .shareToday: return "Bugüne pay koy"
    case .newDate: return "Yeni tarih"
    case .undated: return "Tarihsiz kalsın"
    case .drop: return "Bırak"
    case .less: return "Daha az yaptım…"
    case .more: return "Biraz daha yaptım…"
    case .whole: return "Bütün iş…"
    case .allDone: return "Hepsi bitti"
    case .restore: return "Geri aç"
    case .tomorrow: return "Yarına"
    case .pickDay: return "Bir gün seç"
    case .later: return "Sonra"
    case .day(let d, let o): return dayName(d, o)
    case .amount(let a, let u): return cap(amount(a, u))
    }
}

private func words(_ s: Home.Say) -> String {
    switch s {
    case .note(let n): return n
    case .undated: return "Tarihi yok, ben tutuyorum."
    case .holding(let d, let o): return "\(dayName(d, o)) için tutuyorum."
    case .lastHour(let t): return "Son saat \(t.hhmm)."
    case .deadlinePassed: return "Teslim tarihi geçti."
    case .freeUntil(let t): return "Şimdi ile \(t.hhmm) arası boş."
    case .noShareToday: return "Bugün bunun payı yok."
    case .nextShare(let d, let o, let a, let u): return "Sırada \(dayName(d, o).lowercased()) \(amount(a, u))."
    case .shareClosed: return "Bugünkü kısım kapandı."
    case .closed: return "Kapanmıştı."
    case .dropped: return "Bırakmıştın."
    case .passed(let d, let o, let t, let p): return "\(o == -1 ? "Dün" : d.iso) \(t?.hhmm ?? p.map { "\($0)" } ?? "")."
    case .closeIfDone: return "Yaptıysan kapatayım."
    case .closeWhenDone: return "Bitince kapatayım."
    case .bringToday: return "İstersen bugüne alayım."
    case .bringForward: return "Bugün hafif; istersen öne alayım."
    case .newDate: return "Yeni bir tarih koyalım mı?"
    case .reopen: return "İstersen geri açarım."
    case .allDone: return "Hepsi mi bitti?"
    case .shareToday: return "İstersen bugüne pay koyarım."
    }
}

/// A menu as one line: "Bitti · Bugün değil[Yarına · …] · Bırak".
private func tree(_ cs: [Home.Choice]) -> String {
    cs.map { label($0.kind) + ($0.next.isEmpty ? "" : "[" + tree($0.next) + "]") }.joined(separator: " · ")
}
private func tree(_ cs: [ProtoChoice]) -> String {
    cs.map { $0.label + ($0.next.map { "[" + tree($0) + "]" } ?? "") }.joined(separator: " · ")
}
/// The sentence as the prototype's pair [facts, request].
private func talk(_ parts: [Home.SentencePart]) -> [String] {
    [parts.filter { $0.role == .fact }.map { words($0.say) }.joined(separator: " "), parts.filter { $0.role == .request }.map { words($0.say) }.joined(separator: " ")]
}

// MARK: Where native differs from the prototype, by rule (each one named, the rest must be equal)

/// The prototype's words with what is not rule-based taken out, so the rest is compared exactly:
/// - the bot's quoted words from the capture ("… dedin.", display.json `why`) and its own line for a steps share
///   (display.json `line`, said instead of the note): display samples (ruling 7), not derived from the thing;
/// - "Bugün araya sığar gibi." on a quiet pick: the bot chose it for today, a flag the core does not hold (parity §9 gap 1);
/// - "Bugün hafif; …" on a day that is not light: native says it only when the day weighs light or open (the header's weight rule).
private func expectedTalk(_ p: ProtoPop, thing: Thing, light: Bool, load: String) -> [String] {
    let shown = (load == "day_full" ? display.packed : display.light)[p.thing]
    var facts = p.talk[0], request = p.talk[1]
    if let why = shown?.why, facts.contains(why) { facts = facts.replacingOccurrences(of: " " + why, with: "").replacingOccurrences(of: why, with: "") }
    if let line = shown?.line, facts == line { facts = thing.note ?? "" }
    facts = facts.replacingOccurrences(of: " Bugün araya sığar gibi.", with: "")
    // Native: a closed or dropped thing's pop says the request alone; the head row already says its state.
    if facts == "Kapanmıştı." || facts == "Bırakmıştın." { facts = "" }
    if !light && request == "Bugün hafif; istersen öne alayım." { request = "İstersen bugüne alayım." }
    return [facts, request]
}

/// Menus that differ, with the native menu and why.
private let menuDifferences: [String: (native: String, why: String)] = [
    "share:fizik": ("Bitti · Bugün değil[Yarına · Bir gün seç[Pazartesi · Salı · Çarşamba · Perşembe]] · Bütün iş…[Hepsi bitti · Bırak]",
                    "today's share is one step: no amount lies below it (the prototype lists the undone step by name, which closes the work, the same as Bitti)"),
]

private func isLight(_ s: OffloadState) -> Bool { [.light, .open].contains(Home.weight(s, on: clock.day, now: clock)) }

@Test(arguments: ["day_light", "day_full"])
func menusAndSentencesAreThePrototypes(_ name: String) throws {
    let s = try fixture(name), pops = try #require(proto.pops[name])
    #expect(pops.count >= 12)
    for (key, p) in pops.sorted(by: { $0.key < $1.key }) {
        let t = try #require(s[ThingID(p.thing)], "\(key)")
        let menu = tree(Home.choices(t, now: clock)), want = tree(p.menu)
        if let d = menuDifferences[key] {
            #expect(menu == d.native && menu != want, "\(name) \(key): \(d.why)")
        } else {
            #expect(menu == want, "\(name) \(key)")
        }
        #expect(talk(Home.sentence(t, in: s, now: clock)) == expectedTalk(p, thing: t, light: isLight(s), load: name), "\(name) \(key)")
    }
}

@Test func neitherFixtureDayWeighsLight() throws {
    // The prototype says "Bugün hafif" to every waiting thing, on its full day too. By the header's weight rule the
    // light fixture is full (seven things on today: the core counts the two quiet picks, parity §9 gap 1), so native
    // asks without "Bugün hafif" there.
    #expect(Home.weight(try fixture("day_light"), on: clock.day, now: clock) == .full)
    #expect(!isLight(try fixture("day_full")))
    var empty = try fixture("day_empty")
    #expect(isLight(empty))
    empty.things.append(Thing(id: "w", title: "Bekleyen"))
    #expect(talk(Home.sentence(empty["w"]!, in: empty, now: clock)) == ["Tarihi yok, ben tutuyorum.", "Bugün hafif; istersen öne alayım."])
}

@Test func popGoldensSayWhatThePrototypeSays() throws {
    let states = try load(StatesFile.self, "states.json").states
    var n = 0
    for (id, says) in proto.states.sorted(by: { $0.key < $1.key }) {
        guard let p = says.pop, let spec = states[id] else { continue }
        let out = Reducer.reduce(try fixture(spec.fixture), spec.ops, now: clock)
        let t = try #require(out.state[ThingID(p.thing)])
        #expect(talk(Home.sentence(t, in: out.state, now: clock)) == expectedTalk(p, thing: t, light: isLight(out.state), load: spec.fixture), "\(id)")
        let key = p.thing == "donem" || p.thing == "fizik" ? "share:" + p.thing : p.thing
        if let d = menuDifferences[key] { #expect(tree(Home.choices(t, now: clock)) == d.native, "\(id)") } else { #expect(tree(Home.choices(t, now: clock)) == tree(p.menu), "\(id)") }
        n += 1
    }
    #expect(n >= 12, "every pop and menu golden checked")
    // Rule-based end to end (no display words in them): the passed deadline, the closed share, the closed thing.
    let closed = Reducer.reduce(try fixture("day_light"), [Op(.close("donem"))], now: clock).state
    #expect(talk(Home.sentence(closed["donem"]!, in: closed, now: clock)) == ["Bugünkü kısım kapandı.", "Hepsi mi bitti?"])
    let light = try fixture("day_light")
    #expect(Home.sentence(light["burs"]!, in: light, now: clock).map(\.role) == [.fact, .fact, .request])
    #expect(talk(Home.sentence(light["burs"]!, in: light, now: clock))[0].hasSuffix("Teslim tarihi geçti."))
}

// MARK: Every choice, through the Session

private func leaves(_ cs: [Home.Choice], parent: Home.ChoiceKind? = nil) -> [(Home.Choice, Home.ChoiceKind?)] {
    cs.flatMap { c in c.next.isEmpty ? [(c, parent)] : leaves(c.next, parent: c.kind) }
}

/// What a choice must have changed in its thing (`b` after, `a` before).
private func changedAsExpected(_ c: Home.Choice, parent: Home.ChoiceKind?, _ a: Thing, _ b: Thing, in s: OffloadState) -> Bool {
    let today = clock.day, share = b.work?.share(on: today)
    switch c.kind {
    case .done: return b.state == .done || share?.status == .closed
    case .drop: return b.state == .dropped
    case .restore: return b.state == .open && (a.state != .open || share?.status == .open)
    case .allDone: return b.state == .done
    case .notToday, .tomorrow:
        return b.work != nil ? share?.status == .skipped : b.schedule.day == today.adding(days: 1)
    case .toToday: return DayView.things(s, on: today, today: today).contains { $0.id == b.id }
    case .shareToday: return b.pickedFor == today
    case .day(let d, _): return parent == .newDate ? b.deadline == Deadline(day: d) : b.schedule.day == d
    case .undated: return b.deadline == nil
    case .later: return b.schedule == .none
    case .amount(let x, _):
        let before = a.work?.share(on: today)?.done ?? 0
        return b.state == .done || share?.status == .closed && share?.done == (parent == .less ? x : before + x)
    case .newDate, .less, .more, .whole, .pickDay: return false
    }
}

@Test func everyChoiceAppliesThroughTheSessionAndUndoes() throws {
    let states = try load(StatesFile.self, "states.json").states
    var bases = [try fixture("day_light"), try fixture("day_full")]
    for id in ["pop.closedShare", "pop.done"] {
        let spec = try #require(states[id])
        bases.append(Reducer.reduce(try fixture(spec.fixture), spec.ops, now: clock).state)
    }
    var n = 0
    for base in bases {
        for t in base.things {
            for (c, parent) in leaves(Home.choices(t, now: clock)) {
                let action = try #require(c.action)
                var session = Session(Snapshot(state: base))
                #expect(session.handle(.choose(t.id, action), at: at) == [.persist], "\(t.id) \(c.kind) applies")
                let after = try #require(session.state[t.id])
                #expect(changedAsExpected(c, parent: parent, t, after, in: session.state), "\(t.id) \(c.kind) under \(parent.map { "\($0)" } ?? "-")")
                #expect(session.handle(.undo, at: at) == [.persist])
                #expect(session.state == base, "\(t.id) \(c.kind) undoes")
                n += 1
            }
        }
    }
    #expect(n > 150)
}

@Test func fixedEntriesHaveNoPop() throws {
    let s = try fixture("day_light")
    let fixed = try #require(s.things.first { $0.kind == .fixed })
    #expect(Home.choices(fixed, now: clock).isEmpty && Home.sentence(fixed, in: s, now: clock).isEmpty)
}

@Test func theListsAreRules() {
    // Yeni tarih: tomorrow, the coming Monday and that week's Friday, from any day.
    #expect(Home.newDates(day("2026-11-28")) == [day("2026-11-29"), day("2026-11-30"), day("2026-12-04")])
    #expect(Home.newDates(day("2026-11-29")) == [day("2026-11-30"), day("2026-12-04")], "Sunday: tomorrow is the Monday")
    #expect(Home.newDates(day("2026-12-03")) == [day("2026-12-04"), day("2026-12-07"), day("2026-12-11")])
    // Daha az: the rungs below today's share, never the share itself or more.
    #expect(Home.rungs(.hours).filter { $0 < 1 } == [0.5])
    #expect(Home.rungs(.hours).filter { $0 < 6 } == [0.5, 1, 2])
    #expect(Home.rungs(.steps).filter { $0 < 3 } == [1, 2])
}

@Test func aWorkWithNoShareTodayAndASkippedShare() throws {
    let s = try fixture("day_light")
    var noShare = s["donem"]!
    noShare.work!.shares.removeAll { $0.day == clock.day }
    #expect(tree(Home.choices(noShare, now: clock)) == "Bugüne pay koy · Bütün iş…[Hepsi bitti · Bırak]")
    #expect(talk(Home.sentence(noShare, in: s, now: clock)) == ["Bugün bunun payı yok. Sırada yarın 4 saat.", "İstersen bugüne pay koyarım."])
    let skipped = Reducer.reduce(s, [Op(.notToday("donem"))], now: clock).state
    #expect(tree(Home.choices(skipped["donem"]!, now: clock)) == "Geri aç")
    #expect(talk(Home.sentence(skipped["donem"]!, in: skipped, now: clock))[1] == "İstersen geri açarım.")
}
