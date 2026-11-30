import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

/// A fixed fake state: a small thing today, a timed entry, a weekly class, a work with a deadline,
/// and one thing closed today.
func sampleState(_ n: Now = saturday) throws -> OffloadState {
    let out = Reducer.reduce(OffloadState(), try ops("""
    {"ops":[
     {"op":"add","title":"Çamaşırları as","area":"home","day":"2026-11-28"},
     {"op":"add","title":"Dişçi","kind":"fixed","area":"myself","day":"2026-11-28","time":"16:00"},
     {"op":"add","title":"Fizik","kind":"fixed","area":"school","weekly":"tue","time":"10:00","minutes":110},
     {"op":"add","title":"Dönem projesi","area":"school","hours":20,"deadline":"2026-12-04"},
     {"op":"add","title":"Faturayı öde","area":"official","deadline":"2026-11-30","deadline_time":"17:00"},
     {"op":"add","title":"Annemi ara","area":"social"}
    ]}
    """), now: n)
    #expect(out.rejected.isEmpty)
    return Reducer.reduce(out.state, [Op(.close("n6"))], now: n).state
}

private func body(_ r: HTTPRequest) -> JSONValue { JSONValue.parse(r.body!)! }
private func field(_ v: JSONValue, _ path: String...) -> JSONValue? {
    var cur: JSONValue? = v
    for k in path { if case .object(let o)? = cur { cur = o[k] } else { return nil } }
    return cur
}

@Test func requestMatchesSnapshot() throws {
    let r = Interpreter.request(transcript: "ya şey, yarın akşam annemi arayacağım, bir de faturayı hallettim",
                                state: try sampleState(), now: saturday, key: "sk-fake-key")
    let file = fixtures.appendingPathComponent("request_snapshot.json")
    let pretty: (Data) -> String = { d in
        let e = JSONEncoder()
        e.outputFormatting = [.sortedKeys, .prettyPrinted, .withoutEscapingSlashes]
        return String(data: try! e.encode(JSONValue.parse(d)!), encoding: .utf8)! + "\n"
    }
    let actual = pretty(r.body!)
    if ProcessInfo.processInfo.environment["OFFLOAD_RECORD"] == "1" {
        try actual.write(to: file, atomically: true, encoding: .utf8)
    }
    let expected = try String(contentsOf: file, encoding: .utf8)
    #expect(actual == expected, "request body changed; rerun with OFFLOAD_RECORD=1 after reviewing the diff")
}

@Test func requestShapeFollowsTheDocs() throws {
    let r = Interpreter.request(transcript: "x", state: OffloadState(), now: saturday, key: "sk-fake-key")
    #expect(r.method == "POST")
    #expect(r.url.absoluteString == "https://api.anthropic.com/v1/messages")
    #expect(r.headers == ["x-api-key": "sk-fake-key", "anthropic-version": "2026-10-21", "content-type": "application/json"])
    let b = body(r)
    #expect(field(b, "model") == .string("claude-sonnet-5-5"))
    // No structured-output format by default: the schema travels in the system prompt.
    #expect(field(b, "output_config", "format") == nil)
    #expect(field(b, "output_config", "effort") == .string("low"))
    var structured = InterpreterConfig()
    structured.structured = true
    let sb = body(Interpreter.request(transcript: "x", state: OffloadState(), now: saturday, key: "k", config: structured))
    #expect(field(sb, "output_config", "format", "schema") == FastSchema.wire)
    // 2026-10-21 rejects sampling parameters; Haiku 5.5 rejects prefill and budget_tokens.
    for k in ["temperature", "top_p", "top_k", "thinking", "tools", "tool_choice"] { #expect(field(b, k) == nil) }
    guard case .array(let messages)? = field(b, "messages") else { Issue.record("no messages"); return }
    #expect(messages.count == 1)
    #expect(field(messages[0], "role") == .string("user"))
    // The key travels only in the header.
    #expect(!String(data: r.body!, encoding: .utf8)!.contains("sk-fake-key"))
}

@Test func requestIsDeterministic() throws {
    let s = try sampleState()
    let a = Interpreter.request(transcript: "t", state: s, now: saturday, key: "k")
    let b = Interpreter.request(transcript: "t", state: s, now: saturday, key: "k")
    #expect(a == b)
}

@Test func systemPromptIsStableAndCacheable() throws {
    let a = body(Interpreter.request(transcript: "bir", state: OffloadState(), now: saturday, key: "k"))
    let b = body(Interpreter.request(transcript: "iki", state: try sampleState(), now: now("2026-12-01", "09:00"), key: "k"))
    #expect(field(a, "system") == field(b, "system"))
    guard case .array(let blocks)? = field(a, "system") else { Issue.record("no system"); return }
    #expect(field(blocks[0], "cache_control", "type") == .string("ephemeral"))
    #expect(AppLanguage.allCases.allSatisfy { !Prompt.system($0).contains("!") })
}

@Test func schemaCopyEqualsTheCoreFile() throws {
    let file = repoRoot.appendingPathComponent("ios/OffloadCore/Schema/operations.schema.json")
    let onDisk = JSONValue.parse(try Data(contentsOf: file))
    #expect(onDisk == OperationsSchema.json)
}

/// Structured-output limits (docs, read 2026-11-29): at most 24 optional parameters and 16 union-typed
/// parameters across the schema; no oneOf; every object closed.
@Test func schemaStaysWithinStructuredOutputLimits() {
    var optional = 0, unions = 0, open = 0, oneOf = 0
    func walk(_ v: JSONValue) {
        guard case .object(let o) = v else { if case .array(let a) = v { a.forEach(walk) }; return }
        if o["oneOf"] != nil { oneOf += 1 }
        if case .object(let props)? = o["properties"] {
            if o["additionalProperties"] != .bool(false) { open += 1 }
            var required: Set<String> = []
            if case .array(let r)? = o["required"] { for case .string(let s) in r { required.insert(s) } }
            optional += props.keys.filter { !required.contains($0) }.count
            for (_, p) in props { if case .array? = field(p, "type") { unions += 1 } }
        }
        o.values.forEach(walk)
    }
    walk(FastSchema.wire)
    #expect(optional <= 24)
    #expect(unions <= 16)
    #expect(open == 0 && oneOf == 0)
    #expect(field(OperationsSchema.wire, "$schema") == nil && field(OperationsSchema.wire, "$id") == nil)
}

@Test func userMessageCarriesNowTableThingsAndTranscript() throws {
    let text = Prompt.userMessage(transcript: "yarın bankaya", state: try sampleState(), now: saturday)
    #expect(text.contains("now: Cumartesi 28 Kasım 2026, 12:40"))
    #expect(text.contains("2026-11-29 Paz 29 Kas (yarın)"))
    #expect(text.contains("<transcript>\nyarın bankaya\n</transcript>"))
    #expect(text.contains(#""id":"n4""#) && text.contains(#""today":"#))
    // Closed today stays visible (for "geri aç"); its state is named.
    #expect(text.contains(#""state":"done""#))
}

@Test func compactThingsLeaveOutOldClosedThings() throws {
    let s = try sampleState()
    let tomorrow = now("2026-11-29", "09:00")
    #expect(Prompt.things(s, now: saturday).count == 6)
    #expect(Prompt.things(s, now: tomorrow).count == 5)
}

@Test func keyCheckIsAFreeModelsCall() async {
    let t = FakeTransport([.response(HTTPResponse(status: 200, body: Data("{}".utf8))),
                           .response(errorResponse(401, type: "authentication_error")),
                           .failure(.offline)])
    let i = Interpreter(transport: t)
    #expect(await i.check(key: " sk-fake ") == .valid)
    #expect(await i.check(key: "sk-bad") == .failed(.keyRejected))
    #expect(await i.check(key: "sk-x") == .failed(.offline))
    #expect(await i.check(key: "  ") == .failed(.noKey))
    let seen = await t.seen
    #expect(seen.count == 3)
    #expect(seen[0].method == "GET" && seen[0].url.absoluteString == "https://api.anthropic.com/v1/models/claude-sonnet-5-5")
    #expect(seen[0].headers["x-api-key"] == "sk-fake")
    #expect(seen[0].body == nil)
}

@Test func answerWrappedInAFenceStillParses() {
    #expect(Interpreter.jsonObject(in: "```json\n{\"ops\":[]}\n```") == "{\"ops\":[]}")
    #expect(Interpreter.jsonObject(in: "{\"ops\":[]}") == "{\"ops\":[]}")
}
