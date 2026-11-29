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

/// Sends one request. The app uses `URLSessionTransport`; tests inject canned responses.
public protocol Transport: Sendable {
    func send(_ request: HTTPRequest) async throws(TransportError) -> HTTPResponse
}
