import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

// Things said in order (`Thing.after`; decision log §93, docs/research/relations_proposal_2026-12-10.md),
// behind `AgentConfig.relations`. Fake things only.

private let relationsOn: AgentConfig = { var c = AgentConfig(); c.relations = true; return c }()
private let today = saturday.day

/// Laundry on today, the market after it with no day, a library book waiting, a class at 15:00.
private func home(linked: Bool = true) -> OffloadState {
    OffloadState(things: [
        Thing(id: "t1", title: "Çamaşırları as", area: .home, pickedFor: today),
        Thing(id: "t2", title: "Markete git", area: .home, after: linked ? "t1" : nil),
        Thing(id: "t3", title: "Kitap iadesi", area: .school),
        Thing(id: "f1", title: "Fizik dersi", area: .school, kind: .fixed, when: .time(today, time("15:00"))),
    ])
}

private func run(_ words: String, _ script: [[JSONValue]], state: OffloadState = home(), config: AgentConfig = relationsOn) async -> (AssistResult, FakeTransport) {
    let t = FakeTransport(script)
    let call = Session.AssistCall(token: 1, heldID: 1, words: words, conversation: Conversation(id: "a1"), state: state, now: saturday)
    return (await Agent(transport: t, config: config).turn(call, key: "k"), t)
}

private func relationsRig(_ state: OffloadState = home(), script: [[JSONValue]]) -> Rig {
    var rig = Rig(state, script: script)
    rig.agent.config.relations = true
    return rig
}

private func parts(_ t: FakeTransport) -> (system: String, tools: JSONValue) {
    guard case .array(let sys)? = t.body(0)["system"], case .object(let block) = sys[0], case .string(let system)? = block["text"],
          let tools = t.body(0)["tools"] else { return ("", .null) }
    return (system, tools)
}

private func tool(_ tools: JSONValue, _ name: String) -> [String: JSONValue] {
    guard case .array(let all) = tools else { return [:] }
    for case .object(let t) in all where t["name"] == .string(name) { return t }
    return [:]
}

// MARK: - What the model is sent

@Test func withRelationsOffEverythingSentIsWhatItWasWhateverIsStored() async throws {
    #expect(AgentConfig().relations == false, "off until it is verified live and the home draws it")
    let script: [[JSONValue]] = [[text("Buradayım.")]]
    let (_, plain) = await run("merhaba", script, state: home(linked: false), config: AgentConfig())
    let (_, stored) = await run("merhaba", script, state: home(), config: AgentConfig())
    let sent = String(decoding: stored.seen[0].body ?? Data(), as: UTF8.self)
    #expect(!sent.contains(#""after""#) && !sent.contains(#"\"after\""#) && !sent.contains("IN ORDER") && !sent.contains("said in order"))
    #expect(parts(plain).system == parts(stored).system && parts(plain).tools == parts(stored).tools)
    #expect(Agent.system(.turkish, reminders: false, memory: false, relations: false) == Agent.system(.turkish, reminders: false))
    #expect(Agent.tools(reminders: false, memory: false, relations: false) == Agent.tools(reminders: false))
    #expect(Agent.tools(reminders: true, memory: true, relations: false) == Agent.tools(reminders: true, memory: true))
    // The bot is not shown the order, so the market reads as a thing that waits.
    #expect(stored.sent(0).contains(#"WAITING (no day, no deadline):\n{\"area\":\"home\",\"id\":\"t2\",\"title\":\"Markete git\"}"#), "\(stored.sent(0))")
}

@Test func withRelationsOffAStrayAfterIsDroppedNotApplied() async throws {
    let (r, t) = await run("kargoyu al", [[use("add", #"{"title":"Kargoyu al","after":"t1"}"#), use("edit", #"{"id":"t3","after":"t1","note":"cumartesi"}"#)]],
                           state: home(linked: false), config: AgentConfig())
    #expect(t.seen.count == 1 && r.toolErrors.isEmpty)
    #expect(r.conversation.workingState.things.allSatisfy { $0.after == nil })
    #expect(r.conversation.workingState["t3"]?.note == "cumartesi" && r.conversation.workingState["n1"] != nil)
}

@Test func withRelationsOnThePromptGainsItsSectionAndTheAfterFieldAndNothingElse() async throws {
    let (_, t) = await run("merhaba", [[text("Buradayım.")]])
    let (system, tools) = parts(t)
    let base = Agent.system(.turkish, reminders: false)
    let language = "\n\nLANGUAGE: write every line, question and ready answer in Turkish."
    #expect(system.hasPrefix(String(base.dropLast(language.count))) && system.hasSuffix(language) && system.contains("THINGS SAID IN ORDER"))
    #expect(system.contains("never copy their day to it") && system.contains("It is never blocked, stuck, late or waiting on something"))
    #expect(!system.contains("version:"), "the version line is not sent")
    // With memory too: the memory section first, then this one.
    let both = Agent.system(.turkish, reminders: false, memory: true, relations: true)
    #expect(both.hasPrefix(String(Agent.system(.turkish, reminders: false, memory: true).dropLast(language.count))) && both.contains("THINGS SAID IN ORDER"))
    // The tools: the same list in the same order; add and edit gain `after`, and nothing else differs.
    guard case .array(let all) = tools, case .array(let before) = Agent.tools(reminders: false) else { Issue.record(); return }
    #expect(all.count == before.count)
    for (a, b) in zip(all, before) {
        guard case .object(var now) = a, case .object(var schema)? = now["input_schema"], case .object(var props)? = schema["properties"] else { Issue.record(); continue }
        let had = props.removeValue(forKey: "after") != nil
        #expect(had == ["add", "edit"].contains { now["name"] == .string($0) }, "\(now["name"] ?? .null)")
        schema["properties"] = .object(props)
        now["input_schema"] = .object(schema)
        #expect(JSONValue.object(now) == b)
    }
    guard case .object(let edit)? = tool(tools, "edit")["input_schema"], case .object(let props)? = edit["properties"], case .object(let after)? = props["after"] else { Issue.record(); return }
    #expect(after["type"] == .array([.string("string"), .string("null")]), "null takes a thing out of the order")
    guard case .array(let withMemory) = Agent.tools(reminders: false, memory: true, relations: true) else { Issue.record(); return }
    #expect(Array(withMemory.prefix(all.count)) == all && withMemory.count == all.count + 2)
}

@Test func thePromptVersionNamesRelationsAndTheDefaultIsUnchanged() {
    #expect(PromptVersions.agent(reminders: false, memory: false, relations: false) == PromptVersions.agent(reminders: false))
    #expect(PromptVersions.agent(reminders: false, memory: true, relations: false) == PromptVersions.agent(reminders: false, memory: true))
    #expect(PromptVersions.agent(reminders: false, memory: false, relations: true)
        == PromptVersions.agent(reminders: false) + "+relations-2026-12-10.1+relations-tools-2026-12-10.1")
    #expect(PromptVersions.agent(reminders: true, memory: true, relations: true)
        == PromptVersions.agent(reminders: true, memory: true) + "+relations-2026-12-10.1+relations-tools-2026-12-10.1")
    #expect(Session().promptVersion == PromptVersions.agent(reminders: false), "the trace's default matches AgentConfig()")
}

@Test func theViewNamesWhatEachThingComesAfterAndWhyItIsOnToday() async throws {
    let (_, t) = await run("merhaba", [[text("Buradayım.")]])
    let sent = t.sent(0)
    #expect(sent.contains(#"{\"after\":\"t1\",\"area\":\"home\",\"id\":\"t2\",\"on_today\":\"said in order with a thing on today (no day of its own)\",\"title\":\"Markete git\"}"#), "\(sent)")
    #expect(sent.contains(#"WAITING (no day, no deadline):\n{\"area\":\"school\",\"id\":\"t3\",\"title\":\"Kitap iadesi\"}"#), "the market is not listed as waiting")
    // A closed middle is skipped in what the bot reads: it sees the open thing each one comes after.
    var s = home()
    s.things.append(Thing(id: "t4", title: "Ekmek al", area: .home, after: "t2"))
    s = Reducer.reduce(s, [Op(.close("t2"))], now: saturday).state
    let (_, closed) = await run("merhaba", [[text("Buradayım.")]], state: s)
    #expect(closed.sent(0).contains(#"{\"after\":\"t1\",\"area\":\"home\",\"id\":\"t4\","#) && !closed.sent(0).contains(#"\"after\":\"t2\""#), "\(closed.sent(0))")
}

// MARK: - The tools

@Test func twoNewThingsInOrderTakeOneRequestTheLaterNamedByTitle() async throws {
    let (r, t) = await run("önce bankaya gideceğim sonra kargoyu alacağım", [[
        use("add", #"{"title":"Bankaya git","area":"official"}"#), use("add", #"{"title":"Kargoyu al","after":"Bankaya git"}"#),
    ]], state: home(linked: false))
    #expect(t.seen.count == 1 && r.toolErrors.isEmpty, "a quiet end: both went through")
    let s = r.conversation.workingState
    #expect(s["n2"]?.after == "n1" && s["n1"]?.after == nil && s["n2"]?.schedule == When.none)
    #expect(r.conversation.toolCalls[1].result == #"{"after":"n1","id":"n2","ok":"add","sits":"waiting (no day)","title":"Kargoyu al"}"#)
    // The Session applies the same operations: the order is in his real things, and one "Geri al" takes it all back.
    var rig = relationsRig(home(linked: false), script: [[
        use("add", #"{"title":"Bankaya git","area":"official"}"#), use("add", #"{"title":"Kargoyu al","after":"Bankaya git"}"#),
    ]])
    await rig.say("önce bankaya gideceğim sonra kargoyu alacağım")
    #expect(rig.thing("Kargoyu al")?.after == rig.thing("Bankaya git")?.id && rig.session.canUndo)
    await rig.send(.undo)
    #expect(rig.session.state == home(linked: false))
}

@Test func anExistingThingIsLinkedUnlinkedAndSentToTheEndOfARun() async throws {
    let (linked, _) = await run("iadeyi marketten sonra yapacağım", [[use("edit", #"{"id":"t3","after":"t1"}"#)]])
    #expect(linked.conversation.workingState["t3"]?.after == "t2", "laundry already has the market after it")
    #expect(linked.conversation.toolCalls[0].result.contains(#""after":"t2""#), "the result says where it went")
    let (cleared, t) = await run("sırası fark etmez", [[use("edit", #"{"id":"t2","after":null}"#)]])
    #expect(cleared.conversation.workingState["t2"]?.after == nil && t.seen.count == 1)
    #expect(cleared.applied == [Op(.edit("t2", ThingPatch(after: .clear)))])
}

@Test func anOrderThatCannotBeSetAnswersWithATypedErrorAndAppliesNothing() async throws {
    let again: [JSONValue] = [use("say", #"{"text":"Olduğu gibi duruyor."}"#)]
    let (loop, a) = await run("çamaşır marketten sonra", [[use("edit", #"{"id":"t1","after":"t2"}"#)], again])
    #expect(loop.toolErrors == ["after_itself"] && loop.applied.isEmpty && a.sent(1).contains("would come after itself"))
    let (fixed, b) = await run("dersten sonra market", [[use("edit", #"{"id":"t2","after":"f1"}"#)], again])
    #expect(fixed.toolErrors == ["not_for_fixed_entry"] && fixed.applied.isEmpty && b.sent(1).contains("after takes plain things only"))
    let (unknown, c) = await run("kargoyu al", [[use("add", #"{"title":"Kargoyu al","after":"Çamaşır"}"#)], again])
    #expect(unknown.toolErrors == ["unknown_id"] && unknown.applied.isEmpty, "a title that is not exact is not guessed at")
    #expect(c.sent(1).contains("close_matches") && c.sent(1).contains("Çamaşırları as"))
    var s = home()
    s = Reducer.reduce(s, [Op(.close("t1"))], now: saturday).state
    let (closed, d) = await run("kargoyu al", [[use("add", #"{"title":"Kargoyu al","after":"t1"}"#)], again], state: s)
    #expect(closed.toolErrors == ["already_closed"] && d.sent(1).contains("Çamaşırları as") && d.sent(1).contains("is already closed"), "\(d.sent(1))")
}

@Test func movingOrClosingAThingOfARunNeedsNoYesAndChangesOnlyThatThing() async throws {
    let (moved, t) = await run("çamaşırı yarına al", [[use("move", #"{"id":"t1","day":"2026-11-29","when_said":"yarına"}"#)]])
    #expect(t.seen.count == 1 && moved.toolErrors.isEmpty && moved.conversation.drafts.isEmpty, "not held as a draft")
    let s = moved.conversation.workingState
    #expect(s["t2"] == home()["t2"] && DayView.things(s, on: today.adding(days: 1), today: today).map(\.id) == ["t1", "t2"])
    let (done, u) = await run("çamaşırı astım", [[use("close", #"{"id":"t1"}"#)]])
    #expect(u.seen.count == 1 && done.conversation.drafts.isEmpty && done.conversation.workingState["t2"] == home()["t2"])
    // The later thing has no day of its own, so "not today" has nothing to move: the reason says what does.
    let (rider, v) = await run("marketi bugün yapmayacağım", [[use("not_today", #"{"id":"t2"}"#)], [use("move", #"{"id":"t2","day":"2026-11-29"}"#)]])
    #expect(v.sent(1).contains("has no day of its own") && rider.conversation.workingState["t2"]?.pickedFor == today.adding(days: 1))
    #expect(rider.conversation.workingState["t2"]?.after == "t1", "a day of its own does not take it out of the order")
}

@Test func aDraftMayCarryAnOrder() async throws {
    let (r, _) = await run("haftayı düzenle", [[use("propose", #"{"line":"İadeyi marketin arkasına alayım mı?","changes":[{"do":"edit","id":"t3","after":"t2"}]}"#)]])
    guard case .success(.proposal(let d, _, _)) = r.outcome else { Issue.record("\(r.outcome)"); return }
    #expect(d.ops == [Op(.edit("t3", ThingPatch(after: .set("t2"))))] && d.effect.rows.map(\.id) == ["t3"] && r.applied.isEmpty)
}

// MARK: - Stored with his things

@Test func theSnapshotAndTheExportCarryTheOrderAndAnOlderFileLoadsWithoutIt() throws {
    let snap = Snapshot(state: home())
    let back = try JSONDecoder.offload.decode(Snapshot.self, from: try JSONEncoder.offload.encode(snap))
    #expect(back.state == home() && back.state["t2"]?.after == "t1")
    let exported = try JSONDecoder.offload.decode(Snapshot.self, from: try snap.exportData())
    #expect(exported.state["t2"]?.after == "t1")
    let old = try JSONDecoder.offload.decode(Snapshot.self, from: try Data(contentsOf: fixtures.appendingPathComponent("snapshot_pre_agent.json")))
    #expect(!old.state.things.isEmpty && old.state.things.allSatisfy { $0.after == nil })
    #expect(!String(decoding: try JSONEncoder.offload.encode(Snapshot(state: home(linked: false))), as: UTF8.self).contains("after"))
}

// MARK: - The eval cases

@Test func theOrderCasesTurnRelationsOnThemselvesAndTheirExpectationsBite() async throws {
    let line = #"{"id":"x","relations":true,"now":"2026-11-28 12:40","things":[{"id":"t1","title":"Çamaşırları as","day":"today"}],"steps":[{"say":"çamaşırı astıktan sonra kargoyu alacağım","end":"reply","changes":true}],"script":[[{"type":"tool_use","name":"add","input":{"title":"Kargoyu al","after":"t1"}}]],"expect":{"added":1,"things":[{"match":"kargo","day":"none","after":"çamaşır"},{"match":"çamaşır","after":"none"}]}}"#
    let good = await EvalRunner.run(EvalRunner.load(line))
    #expect(good.cases[0].pass, "\(good.cases[0].failures)")
    // The same answer without the order fails, and so does the earlier thing's day copied to the later one.
    let unlinked = await EvalRunner.run(EvalRunner.load(line.replacingOccurrences(of: #","after":"t1""#, with: "")))
    #expect(unlinked.cases[0].failures == ["\"kargo\": comes after nothing, expected çamaşır"], "\(unlinked.cases[0].failures)")
    let dated = await EvalRunner.run(EvalRunner.load(line.replacingOccurrences(of: #","after":"t1""#, with: #","after":"t1","day":"2026-11-28""#)))
    #expect(dated.cases[0].failures == ["\"kargo\": day 2026-11-28, expected none"], "\(dated.cases[0].failures)")
    // Without the case's own flag the field is dropped, so the expectation fails: the flag is what links.
    let off = await EvalRunner.run(EvalRunner.load(line.replacingOccurrences(of: #""relations":true,"#, with: "")))
    #expect(off.cases[0].failures == ["\"kargo\": comes after nothing, expected çamaşır"], "\(off.cases[0].failures)")
    // A starting thing may carry its order, and a change of order is a graded fact.
    let start = EvalRunner.load(#"{"id":"y","now":"2026-11-28 12:40","things":[{"id":"t1","title":"A"},{"id":"t2","title":"B","after":"t1"}],"steps":[]}"#)[0].start
    #expect(start["t2"]?.after == "t1")
    var end = start
    end["t2"]?.after = nil
    #expect(EvalRunner.facts(from: start, to: end, today: today) == ["t2 after none"])
}
