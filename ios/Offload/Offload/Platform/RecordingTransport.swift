import Foundation
import OffloadKit

/// Wraps the real transport: a hard deadline on every request (the request's own timeout plus a margin), so a call
/// always ends, and the last request's facts for Settings → Tanılama. Never records headers (they carry the key)
/// nor the request body; from the body only the model id is read.
struct RecordingTransport: Transport {
    struct Facts: Sendable {
        var at: Date
        var route: String
        var model: String
        var status: Int?
        var errorType: String?
        var errorMessage: String?
        var transportError: String?
        var duration: TimeInterval
        var stopReason: String?
        var tokensIn: Int?
        var tokensOut: Int?
        /// A real call (POST to the Messages API), not the key check.
        var real: Bool { route.hasPrefix("POST") }
    }

    nonisolated(unsafe) static var last: Facts? { didSet { if let f = last, f.real { recent = Array(([f] + recent).prefix(5)) } } }
    /// The last five real requests, newest first.
    nonisolated(unsafe) static var recent: [Facts] = []
    static let margin: TimeInterval = 5

    let base: any Transport

    func send(_ request: HTTPRequest) async throws(TransportError) -> HTTPResponse {
        let start = Date()
        var facts = Facts(at: start, route: request.method + " " + request.url.path, model: Self.model(request.body),
                          duration: 0)
        defer { facts.duration = Date().timeIntervalSince(start); Self.last = facts }
        let base = base
        let deadline = request.timeout + Self.margin
        let result: Result<HTTPResponse, TransportError> = await withTaskGroup(of: Result<HTTPResponse, TransportError>?.self) { g in
            g.addTask {
                do throws(TransportError) { return .success(try await base.send(request)) } catch { return .failure(error) }
            }
            g.addTask {
                try? await Task.sleep(for: .seconds(deadline))
                return Task.isCancelled ? nil : .failure(.timeout)
            }
            var first: Result<HTTPResponse, TransportError> = .failure(.timeout)
            for await r in g { if let r { first = r; break } }
            g.cancelAll()
            return first
        }
        switch result {
        case .success(let r):
            facts.status = r.status
            if let o = try? JSONSerialization.jsonObject(with: r.body) as? [String: Any] {
                if let e = o["error"] as? [String: Any] {
                    facts.errorType = e["type"] as? String
                    facts.errorMessage = e["message"] as? String
                }
                facts.stopReason = o["stop_reason"] as? String
                if let u = o["usage"] as? [String: Any] {
                    facts.tokensIn = u["input_tokens"] as? Int
                    facts.tokensOut = u["output_tokens"] as? Int
                }
            }
            return r
        case .failure(let e):
            facts.transportError = "\(e)"
            throw e
        }
    }

    private static func model(_ body: Data?) -> String {
        guard let body, let o = try? JSONSerialization.jsonObject(with: body) as? [String: Any] else { return "?" }
        return o["model"] as? String ?? "?"
    }

    /// The stored key's shape (never its value): length, the expected prefix, inner whitespace.
    static func keyShape(_ key: String?) -> String {
        guard let key else { return "no key saved" }
        let inner = key.contains { $0.isWhitespace || $0.isNewline }
        return "\(key.count) characters, starts with sk-ant-: \(key.hasPrefix("sk-ant-") ? "yes" : "no"), inner whitespace: \(inner ? "yes" : "no")"
    }

    /// The last request in one line, for "Sına" and Tanılama.
    static var lastLine: String? {
        guard let f = last else { return nil }
        let e = [f.errorType, f.errorMessage, f.transportError].compactMap { $0 }.joined(separator: " · ")
        return "HTTP \(f.status.map(String.init) ?? "none")" + (e.isEmpty ? "" : " · " + e)
    }

    static func report() -> [(String, String)] {
        guard !recent.isEmpty else { return [("Requests", "no real request yet")] }
        return recent.enumerated().map { i, f in
            let t = DateFormatter.localizedString(from: f.at, dateStyle: .none, timeStyle: .medium)
            let err = [f.errorType, f.errorMessage, f.transportError].compactMap { $0 }.joined(separator: " · ")
            let tokens = "\(f.tokensIn.map(String.init) ?? "–") in / \(f.tokensOut.map(String.init) ?? "–") out"
            return ("Request \(i + 1) · \(t)", [String(format: "%.1f s", f.duration), "HTTP \(f.status.map(String.init) ?? "none")",
                                                 "stop: \(f.stopReason ?? "–")", f.model, tokens, err.isEmpty ? nil : err]
                .compactMap { $0 }.joined(separator: " · "))
        }
    }
}

private extension String { func ifEmpty(_ s: String) -> String { isEmpty ? s : self } }
