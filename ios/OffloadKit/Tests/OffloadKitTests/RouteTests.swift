import Foundation
import Testing
import OffloadCore
@testable import OffloadKit

// Direct or through the relay: the same request body, a different base URL and one different header.

private func turnCall(_ words: String) -> Session.AssistCall {
    Session.AssistCall(token: 1, heldID: 1, words: words, conversation: Conversation(id: "a1"), state: OffloadState(), now: saturday)
}

private let relayURL = URL(string: "https://relay.example.test")!

@Test func directIsTheDefaultAndSendsHisKey() async {
    #expect(AgentConfig().connection == .direct)
    let t = FakeTransport([[text("Buradayım.")]])
    _ = await Agent(transport: t).turn(turnCall("merhaba"), key: "sk-ant-fake")
    #expect(t.seen[0].url.absoluteString == "https://api.anthropic.com/v1/messages")
    #expect(t.seen[0].headers["x-api-key"] == "sk-ant-fake" && t.seen[0].headers["offload-install-token"] == nil)
}

@Test func theRelaySendsTheSameBodyWithAnInstallTokenAndNoKey() async {
    let direct = FakeTransport([[text("Buradayım.")]]), relayed = FakeTransport([[text("Buradayım.")]])
    var config = AgentConfig()
    config.connection = .relay(baseURL: relayURL)
    _ = await Agent(transport: direct).turn(turnCall("merhaba"), key: "sk-ant-fake")
    let r = await Agent(transport: relayed, config: config).turn(turnCall("merhaba"), key: "install-token-fake")
    #expect(r.outcome == .success(.reply("Buradayım.")))
    let req = relayed.seen[0]
    #expect(req.url.absoluteString == "https://relay.example.test/v1/messages" && req.method == "POST" && req.timeout == 90)
    #expect(req.headers == ["offload-install-token": "install-token-fake", "anthropic-version": "2026-10-21", "content-type": "application/json"])
    #expect(req.body == direct.seen[0].body, "the relay gets the request body byte for byte")
}

@Test func theRelayChecksTheTokenOnTheSameModelsPath() async {
    var config = AgentConfig()
    config.connection = .relay(baseURL: relayURL)
    let t = FakeTransport([.response(HTTPResponse(status: 200, body: Data("{}".utf8))), .response(errorResponse(401, type: "authentication_error"))])
    let agent = Agent(transport: t, config: config)
    #expect(await agent.check(key: "install-token-fake") == .valid)
    #expect(await agent.check(key: "revoked") == .failed(.keyRejected))
    #expect(t.seen[0].url.absoluteString == "https://relay.example.test/v1/models/claude-sonnet-5-5")
    #expect(t.seen[0].headers["offload-install-token"] == "install-token-fake" && t.seen[0].headers["x-api-key"] == nil)
}

/// The relay's own answers (RELAY_CONTRACT.md) land on the failure kinds the app already shows.
@Test(arguments: [
    (401, "authentication_error", nil, [:], InterpretFailure.keyRejected),
    (402, "billing_error", nil, [:], .spendLimit),
    (429, "rate_limit_error", nil, ["retry-after": "3600"], .rateLimited(retryAfter: 3600)),
    (400, "invalid_request_error", nil, [:], .badRequest(status: 400, type: "invalid_request_error")),
    (502, "api_error", nil, [:], .server(status: 502)),
    (504, "timeout_error", nil, [:], .timeout),
] as [(Int, String, String?, [String: String], InterpretFailure)])
func relayRefusalsMapToTheExistingFailures(_ status: Int, _ type: String, _ code: String?, _ headers: [String: String], _ expected: InterpretFailure) async {
    var config = AgentConfig()
    config.connection = .relay(baseURL: relayURL)
    let t = FakeTransport([.response(errorResponse(status, type: type, code: code, headers: headers))])
    let r = await Agent(transport: t, config: config).turn(turnCall("x"), key: "install-token-fake")
    #expect(r.outcome == .failure(expected) && r.applied.isEmpty)
}
