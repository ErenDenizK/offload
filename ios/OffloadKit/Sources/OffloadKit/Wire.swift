import Foundation

/// One HTTP request as plain data, so the request can be snapshot-tested and the transport swapped.
public struct HTTPRequest: Hashable, Sendable {
    public var url: URL
    public var method: String
    /// Header names in lower case.
    public var headers: [String: String]
    public var body: Data?
    public var timeout: TimeInterval

    public init(url: URL, method: String, headers: [String: String], body: Data?, timeout: TimeInterval) {
        self.url = url
        self.method = method
        self.headers = headers
        self.body = body
        self.timeout = timeout
    }
}

public struct HTTPResponse: Hashable, Sendable {
    public var status: Int
    /// Header names in lower case.
    public var headers: [String: String]
    public var body: Data

    public init(status: Int, headers: [String: String] = [:], body: Data) {
        self.status = status
        self.headers = headers
        self.body = body
    }
}

/// Failures below HTTP: no answer came back at all.
public enum TransportError: Error, Hashable, Sendable {
    case offline
    case timeout
    case cancelled
    case other(String)
}

/// A response whose body arrives in pieces (a server-sent event stream). The pieces may split anywhere,
/// even inside a character. A failure while reading is thrown by `chunks` (a `TransportError`, or a
/// `CancellationError` when the reading task is cancelled).
public struct HTTPStream: Sendable {
    public var status: Int
    /// Header names in lower case.
    public var headers: [String: String]
    public var chunks: AsyncThrowingStream<Data, any Error>

    public init(status: Int, headers: [String: String] = [:], chunks: AsyncThrowingStream<Data, any Error>) {
        self.status = status
        self.headers = headers
        self.chunks = chunks
    }

    /// A whole response as one piece.
    public init(whole r: HTTPResponse) {
        self.init(status: r.status, headers: r.headers, chunks: AsyncThrowingStream { c in c.yield(r.body); c.finish() })
    }
}

/// Sends one request. The app uses `URLSessionTransport`; tests inject canned responses.
public protocol Transport: Sendable {
    func send(_ request: HTTPRequest) async throws(TransportError) -> HTTPResponse
    /// The response as it arrives (used only when `AgentConfig.streaming` is on). The default sends
    /// the request with `send` and hands back the whole body as one piece: correct, only not early.
    func stream(_ request: HTTPRequest) async throws(TransportError) -> HTTPStream
}

extension Transport {
    public func stream(_ request: HTTPRequest) async throws(TransportError) -> HTTPStream {
        HTTPStream(whole: try await send(request))
    }
}
