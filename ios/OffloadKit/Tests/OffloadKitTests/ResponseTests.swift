import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

@Test func parsesOpsAfterAThinkingBlock() {
    let r = Interpreter.parse(message(#"{"ops":[{"op":"add","title":"Çamaşırları as","area":"home","span":"çamaşırları asmam lazım"},{"op":"say","text":"Çamaşırları ekledim."}]}"#, cacheRead: 1500))
    let u = r.understanding
    #expect(u?.ops.count == 2)
    #expect(u?.say == "Çamaşırları ekledim.")
    #expect(u?.rejected.isEmpty == true)
    #expect(u?.requestID == "req_test")
    #expect(r.usage == Usage(input: 1800, output: 220, cacheWrite: 0, cacheRead: 1500))
}

@Test func nullsOutsideEditAreDroppedAndKeptInEdit() throws {
    let r = Interpreter.parse(message(#"{"ops":[{"op":"add","title":"Süt al","group":null,"deadline":null},{"op":"edit","id":"n1","note":null},{"op":"say","text":"Tamam."}]}"#))
    let u = try #require(r.understanding)
    #expect(u.rejected.isEmpty)
    #expect(u.ops[0].action == .add(NewThing(title: "Süt al")))
    #expect(u.ops[1].action == .edit("n1", ThingPatch(note: .clear)))
}

@Test func someBadOpsAreSkippedTheRestKept() throws {
    let r = Interpreter.parse(message(#"{"ops":[{"op":"add","title":"Kira","deadline":"2026-02-30"},{"op":"close","id":"n1"},{"op":"say","text":"Kapattım."}]}"#))
    let u = try #require(r.understanding)
    #expect(u.ops.count == 2)
    #expect(u.rejected.keys.sorted() == [0])
}

@Test func emptyOpsIsUnderstoodNotAFailure() throws {
    let u = try #require(Interpreter.parse(message(#"{"ops":[]}"#)).understanding)
    #expect(u.ops.isEmpty && u.say == nil)
}

@Test(arguments: [
    (#"not json"#, "not ops"),
    (#"{"ops":"x"}"#, "ops not an array"),
    (#"{"ops":[],"say":"x"}"#, "extra key"),
    (#"{"ops":[{"op":"fly"}]}"#, "every op rejected"),
])
func malformedAnswers(_ text: String, _ why: String) {
    let r = Interpreter.parse(message(text))
    guard case .malformed? = r.failure else { Issue.record("\(why): \(r)"); return }
    #expect(r.usage != nil, "a malformed answer is still billed")
}

@Test func responseWithoutATextBlockIsMalformed() {
    let body = #"{"id":"m","type":"message","role":"assistant","content":[{"type":"thinking","thinking":"","signature":"s"}],"stop_reason":"end_turn","usage":{"input_tokens":5,"output_tokens":5}}"#
    #expect(Interpreter.parse(HTTPResponse(status: 200, body: Data(body.utf8))).failure == .malformed("no text block"))
    #expect(Interpreter.parse(HTTPResponse(status: 200, body: Data("<html>".utf8))).failure == .malformed("response is not a JSON object"))
}

@Test func refusalAndCutOffAreTheirOwnStates() {
    let refusal = Interpreter.parse(message("", stop: "refusal"))
    #expect(refusal.failure == .refusal)
    #expect(refusal.usage?.output == 220)
    #expect(Interpreter.parse(message(#"{"ops":[{"op":"add","ti"#, stop: "max_tokens")).failure == .truncated)
}

@Test(arguments: [
    (400, "invalid_request_error", nil as String?, InterpretFailure.badRequest(status: 400, type: "invalid_request_error")),
    (401, "authentication_error", nil, .keyRejected),
    (402, "billing_error", nil, .spendLimit),
    (403, "permission_error", nil, .keyRejected),
    (404, "not_found_error", nil, .badRequest(status: 404, type: "not_found_error")),
    (413, "request_too_large", nil, .badRequest(status: 413, type: "request_too_large")),
    (429, "rate_limit_error", nil, .rateLimited(retryAfter: nil)),
    (429, "rate_limit_error", "enforced_spend_limit_reached", .spendLimit),
    (500, "api_error", nil, .server(status: 500)),
    (500, "timeout_error", nil, .timeout),
    (503, "api_error", nil, .server(status: 503)),
    (504, "timeout_error", nil, .timeout),
    (529, "overloaded_error", nil, .overloaded),
])
func httpErrorsMapToCalmStates(_ status: Int, _ type: String, _ code: String?, _ expected: InterpretFailure) {
    #expect(Interpreter.parse(errorResponse(status, type: type, code: code)).failure == expected)
}

@Test func retryAfterIsRead() {
    let r = Interpreter.parse(errorResponse(429, type: "rate_limit_error", headers: ["retry-after": "12"]))
    #expect(r.failure == .rateLimited(retryAfter: 12))
}

@Test func errorWithAnUnreadableBodyStillMaps() {
    #expect(Interpreter.parse(HTTPResponse(status: 502, body: Data("bad gateway".utf8))).failure == .server(status: 502))
}

@Test func transportFailuresAndMissingKey() async {
    let t = FakeTransport([.failure(.offline), .failure(.timeout), .failure(.other("x"))])
    let i = Interpreter(transport: t)
    #expect(await i.interpret("a", state: .init(), now: saturday, key: "k").failure == .offline)
    #expect(await i.interpret("a", state: .init(), now: saturday, key: "k").failure == .timeout)
    #expect(await i.interpret("a", state: .init(), now: saturday, key: "k").failure == .offline)
    #expect(await i.interpret("a", state: .init(), now: saturday, key: nil).failure == .noKey)
    #expect(await i.interpret("a", state: .init(), now: saturday, key: "").failure == .noKey)
    #expect(await t.seen.count == 3, "no call is made without a key")
}

@Test func everyFailureHasAPolicy() {
    let hold: [InterpretFailure] = [.noKey, .offline, .timeout, .keyRejected, .spendLimit, .rateLimited(retryAfter: 1), .overloaded, .server(status: 500)]
    let stage: [InterpretFailure] = [.badRequest(status: 400, type: nil), .refusal, .truncated, .malformed("x")]
    #expect(hold.allSatisfy { $0.policy == .hold })
    #expect(stage.allSatisfy { $0.policy == .keepOnStage })
}

@Test func urlErrorsMapToTransportErrors() {
    #expect(URLSessionTransport.map(.notConnectedToInternet) == .offline)
    #expect(URLSessionTransport.map(.networkConnectionLost) == .offline)
    #expect(URLSessionTransport.map(.cannotFindHost) == .offline)
    #expect(URLSessionTransport.map(.timedOut) == .timeout)
    #expect(URLSessionTransport.map(.cancelled) == .cancelled)
    #expect(URLSessionTransport.map(.badServerResponse) == .other("URLError \(URLError.Code.badServerResponse.rawValue)"))
}
