import Foundation
import Synchronization

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

// FoundationNetworking gives custom protocols neither the session's headers nor its task,
// so each live stub owns a distinct protocol class; the class identifies the route.
class StubURLProtocol: URLProtocol {
    typealias Handler = RouteTable.Handler
    static let pool: [StubURLProtocol.Type] = [
        StubURLProtocol0.self, StubURLProtocol1.self, StubURLProtocol2.self, StubURLProtocol3.self,
        StubURLProtocol4.self, StubURLProtocol5.self, StubURLProtocol6.self, StubURLProtocol7.self,
        StubURLProtocol8.self, StubURLProtocol9.self, StubURLProtocol10.self, StubURLProtocol11.self,
        StubURLProtocol12.self, StubURLProtocol13.self, StubURLProtocol14.self, StubURLProtocol15.self,
        StubURLProtocol16.self, StubURLProtocol17.self, StubURLProtocol18.self, StubURLProtocol19.self,
        StubURLProtocol20.self, StubURLProtocol21.self, StubURLProtocol22.self, StubURLProtocol23.self,
        StubURLProtocol24.self, StubURLProtocol25.self, StubURLProtocol26.self, StubURLProtocol27.self,
        StubURLProtocol28.self, StubURLProtocol29.self, StubURLProtocol30.self, StubURLProtocol31.self,
        StubURLProtocol32.self, StubURLProtocol33.self, StubURLProtocol34.self, StubURLProtocol35.self,
        StubURLProtocol36.self, StubURLProtocol37.self, StubURLProtocol38.self, StubURLProtocol39.self,
        StubURLProtocol40.self, StubURLProtocol41.self, StubURLProtocol42.self, StubURLProtocol43.self,
        StubURLProtocol44.self, StubURLProtocol45.self, StubURLProtocol46.self, StubURLProtocol47.self,
        StubURLProtocol48.self, StubURLProtocol49.self, StubURLProtocol50.self, StubURLProtocol51.self,
        StubURLProtocol52.self, StubURLProtocol53.self, StubURLProtocol54.self, StubURLProtocol55.self,
        StubURLProtocol56.self, StubURLProtocol57.self, StubURLProtocol58.self, StubURLProtocol59.self,
        StubURLProtocol60.self, StubURLProtocol61.self, StubURLProtocol62.self, StubURLProtocol63.self,
    ]
    private static let routes = Mutex(RouteTable(capacity: pool.count))
    /// Notified whenever a route is released, so waiting sessions can claim it.
    static let releases = ChangeSignal()

    /// Serializes delivery with `stopLoading`, so a stopped load never reaches the client.
    ///
    /// Recursive because a client callback may stop this load on the same thread.
    private let delivery = NSRecursiveLock()
    /// Whether loading was stopped. Guarded by `delivery`.
    private var isStopped = false
    /// The task answering this load.
    private let loading = Mutex<Task<Void, Never>?>(nil)

    /// Carries the protocol instance into its loading task.
    ///
    /// URLProtocol is not Sendable, but URL loading tolerates client callbacks from any
    /// thread, and `delivery` guards the mutable state. A `nonisolated(unsafe)` local is not
    /// enough: Swift 6.2 still rejects the capture.
    private struct UncheckedInstance: @unchecked Sendable {
        let value: StubURLProtocol

        func report(_ event: (any URLProtocolClient, StubURLProtocol) -> Void) {
            value.report(event)
        }
    }

    class var slot: Int { -1 }

    static func acquire(owner: UUID, _ handler: @escaping Handler) -> Int? {
        routes.withLock { $0.acquire(owner: owner, handler) }
    }

    static func release(_ slot: Int, owner: UUID) {
        routes.withLock { $0.release(slot, owner: owner) }
        releases.notify()
    }

    /// Claims a route, waiting up to `timeout` for another session to release one.
    static func acquire(owner: UUID, _ handler: @escaping Handler, waitingUpTo timeout: Duration) async throws
        -> Int?
    {
        do {
            return try await releases.observe(
                timeout: timeout, operation: { acquire(owner: owner, handler) }, matching: { $0 != nil })
        } catch is ObservationTimeout<Int?> {
            return nil
        }
    }

    static func handler(for slot: Int) -> Handler? {
        routes.withLock { $0.handler(for: slot) }
    }

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        // URL loading can start a cancelled task after its session reported itself invalid, when
        // another stub may own the route. Such a task must not be recorded there.
        if let task, task.state != .running {
            client?.urlProtocol(self, didFailWithError: URLError(.cancelled))
            return
        }
        guard let handler = Self.handler(for: type(of: self).slot) else {
            client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
            return
        }
        let recordable = Result { try Self.recordable(request) }
        let instance = UncheckedInstance(value: self)
        // Naming the class avoids capturing the dynamic `Self`, which Swift 6.2 cannot check.
        let task = Task { await StubURLProtocol.load(recordable, with: handler, for: instance) }
        loading.withLock { $0 = task }
    }

    override func stopLoading() {
        delivery.withLock { isStopped = true }
        loading.withLock { $0.take() }?.cancel()
    }

    /// Answers a request and reports the outcome or failure to the client.
    private static func load(
        _ request: Result<URLRequest, any Error>, with handler: Handler, for instance: UncheckedInstance
    ) async {
        do {
            let answer = try await answer(
                try request.get(), followingRedirects: !clientSupportsRedirectsAndChunks, with: handler)
            try await deliver(answer, to: instance)
        } catch {
            instance.report { $0.urlProtocol($1, didFailWithError: error) }
        }
    }

    /// Reports an answer to the client, or throws the error that should fail the request.
    private static func deliver(_ answer: Answer, to instance: UncheckedInstance) async throws {
        switch answer.outcome {
        case .failure(let error):
            throw error
        case .response(let stub):
            let response = try httpResponse(for: answer.request, statusCode: stub.statusCode, headers: stub.headers)
            instance.report { $0.urlProtocol($1, didReceive: response, cacheStoragePolicy: .notAllowed) }
            for chunk in clientSupportsRedirectsAndChunks ? stub.chunks : [stub.body] where !chunk.isEmpty {
                instance.report { $0.urlProtocol($1, didLoad: chunk) }
            }
            instance.report { $0.urlProtocolDidFinishLoading($1) }
        case .stream(let chunks, let contentType, let statusCode):
            let response = try httpResponse(
                for: answer.request, statusCode: statusCode, headers: ["Content-Type": contentType])
            instance.report { $0.urlProtocol($1, didReceive: response, cacheStoragePolicy: .notAllowed) }
            #if canImport(FoundationNetworking)
                let body = try await chunks.reduce(into: Data()) { $0.append($1) }
                instance.report { $0.urlProtocol($1, didLoad: body) }
            #else
                for try await chunk in chunks where !chunk.isEmpty {
                    instance.report { $0.urlProtocol($1, didLoad: chunk) }
                }
            #endif
            instance.report { $0.urlProtocolDidFinishLoading($1) }
        case .redirect(let location, let statusCode):
            let target = redirected(answer.request, to: location, statusCode: statusCode)
            let response = try httpResponse(
                for: answer.request, statusCode: statusCode, headers: ["Location": target.url?.absoluteString ?? ""])
            instance.report { $0.urlProtocol($1, wasRedirectedTo: target, redirectResponse: response) }
            // A session delegate that refuses the redirect receives the redirect response itself.
            instance.report { $0.urlProtocol($1, didReceive: response, cacheStoragePolicy: .notAllowed) }
            instance.report { $0.urlProtocolDidFinishLoading($1) }
        }
    }

    /// Calls the client unless loading was stopped, holding off `stopLoading` meanwhile.
    private func report(_ event: (any URLProtocolClient, StubURLProtocol) -> Void) {
        delivery.withLock {
            guard !isStopped, let client else { return }
            event(client, self)
        }
    }

    /// An outcome and the request it answers, which differs from the original after a redirect.
    struct Answer: Sendable {
        let request: URLRequest
        let outcome: StubOutcome
    }

    #if canImport(FoundationNetworking)
        /// FoundationNetworking traps on a reported redirect and keeps only the last loaded chunk.
        static let clientSupportsRedirectsAndChunks = false
    #else
        /// The URL loading system follows reported redirects and accepts a body in several chunks.
        static let clientSupportsRedirectsAndChunks = true
    #endif

    /// The number of redirects followed for one request before failing.
    static let maximumRedirects = 16

    /// Asks the handler for an outcome, following redirects here when the client cannot.
    static func answer(
        _ original: URLRequest, followingRedirects: Bool, with handler: Handler
    ) async throws -> Answer {
        var request = original
        for _ in 0...maximumRedirects {
            let outcome = try await handler(request)
            guard followingRedirects, case .redirect(let location, let statusCode) = outcome else {
                return Answer(request: request, outcome: outcome)
            }
            try Task.checkCancellation()
            request = redirected(request, to: location, statusCode: statusCode)
        }
        throw URLError(.httpTooManyRedirects)
    }

    /// The request that follows a redirect, with the method and body HTTP clients use.
    static func redirected(_ request: URLRequest, to location: URL, statusCode: Int) -> URLRequest {
        let url = URL(string: location.relativeString, relativeTo: location.baseURL ?? request.url) ?? location
        var next = request
        next.url = url.absoluteURL
        let method = request.httpMethod ?? "GET"
        if (statusCode == 303 && method != "HEAD") || ([301, 302].contains(statusCode) && method == "POST") {
            next.httpMethod = "GET"
            next.httpBody = nil
            next.setValue(nil, forHTTPHeaderField: "Content-Length")
            next.setValue(nil, forHTTPHeaderField: "Content-Type")
        }
        return next
    }

    static func httpResponse(
        for request: URLRequest, statusCode: Int, headers: [String: String]
    ) throws -> HTTPURLResponse {
        guard
            let url = request.url,
            let response = HTTPURLResponse(
                url: url, statusCode: statusCode, httpVersion: "HTTP/1.1", headerFields: headers)
        else {
            throw URLError(.badServerResponse)
        }
        return response
    }

    /// Copies a request, moving a streamed body into `httpBody` so it can be inspected.
    static func recordable(_ request: URLRequest) throws -> URLRequest {
        var copy = request
        if copy.httpBody == nil, let stream = copy.httpBodyStream {
            copy.httpBodyStream = nil
            copy.httpBody = try read(stream)
        }
        return copy
    }

    /// Reads a stream to its end, failing instead of returning a truncated body.
    static func read(_ stream: InputStream) throws -> Data {
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while true {
            let count = stream.read(&buffer, maxLength: buffer.count)
            if count == 0 { return data }
            guard count > 0 else {
                let cause = stream.streamError.map { [NSUnderlyingErrorKey: $0] } ?? [:]
                throw URLError(.requestBodyStreamExhausted, userInfo: cause)
            }
            data.append(buffer, count: count)
        }
    }
}
