import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// The real transport. Never logs the request: its headers carry the key.
public struct URLSessionTransport: Transport {
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func send(_ request: HTTPRequest) async throws(TransportError) -> HTTPResponse {
        do {
            let (data, response) = try await session.data(for: Self.urlRequest(request))
            guard let http = response as? HTTPURLResponse else { throw TransportError.other("not an HTTP response") }
            return HTTPResponse(status: http.statusCode, headers: Self.headers(http), body: data)
        } catch {
            throw Self.map(error)
        }
    }

    #if !canImport(FoundationNetworking)
    /// The body as it arrives, one line at a time (`URLSession.bytes`). The request's timeout is the
    /// session's idle timeout: the longest wait for the next bytes. Cancelling the reading task cancels
    /// the request. Not compiled on Linux (FoundationNetworking has no `bytes(for:)`); Linux uses the
    /// protocol's default, the whole body as one piece.
    public func stream(_ request: HTTPRequest) async throws(TransportError) -> HTTPStream {
        let bytes: URLSession.AsyncBytes, response: URLResponse
        do { (bytes, response) = try await session.bytes(for: Self.urlRequest(request)) } catch { throw Self.map(error) }
        guard let http = response as? HTTPURLResponse else { throw .other("not an HTTP response") }
        let chunks = AsyncThrowingStream<Data, any Error> { c in
            let reading = Task {
                var line = Data()
                do {
                    for try await b in bytes {
                        line.append(b)
                        if b == 0x0A { c.yield(line); line = Data() }
                    }
                    if !line.isEmpty { c.yield(line) }
                    c.finish()
                } catch {
                    c.finish(throwing: Self.map(error))
                }
            }
            c.onTermination = { _ in reading.cancel() }
        }
        return HTTPStream(status: http.statusCode, headers: Self.headers(http), chunks: chunks)
    }
    #endif

    static func urlRequest(_ request: HTTPRequest) -> URLRequest {
        var r = URLRequest(url: request.url, timeoutInterval: request.timeout)
        r.httpMethod = request.method
        r.httpBody = request.body
        for (name, value) in request.headers { r.setValue(value, forHTTPHeaderField: name) }
        return r
    }

    static func headers(_ http: HTTPURLResponse) -> [String: String] {
        var headers: [String: String] = [:]
        for (k, v) in http.allHeaderFields {
            if let k = k as? String, let v = v as? String { headers[k.lowercased()] = v }
        }
        return headers
    }

    static func map(_ error: any Error) -> TransportError {
        switch error {
        case let e as TransportError: return e
        case let e as URLError: return map(e.code)
        case is CancellationError: return .cancelled
        default: return .other(String(describing: type(of: error)))
        }
    }

    static func map(_ code: URLError.Code) -> TransportError {
        switch code {
        case .timedOut: return .timeout
        case .cancelled: return .cancelled
        case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost,
             .dnsLookupFailed, .dataNotAllowed, .internationalRoamingOff, .callIsActive:
            return .offline
        default: return .other("URLError \(code.rawValue)")
        }
    }
}
