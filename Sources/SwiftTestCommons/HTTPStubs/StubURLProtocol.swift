import Foundation
import Synchronization

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

// FoundationNetworking gives custom protocols neither the session's headers nor its task,
// so each live stub owns a distinct protocol class; the class identifies its slot.
class StubURLProtocol: URLProtocol {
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

    /// The position of this class in ``pool``; the unpooled base class has none.
    class var slot: Int { -1 }

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        // URL loading can start a cancelled task after its session reported itself invalid, when
        // another stub may own the slot. Such a task must not be recorded there.
        if let task, task.state != .running {
            client?.urlProtocol(self, didFailWithError: URLError(.cancelled))
            return
        }
        guard let handler = SlotRegistry.shared.handler(for: type(of: self).slot) else {
            client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
            return
        }
        let recordable = Result { try RequestBody.recordable(request) }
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
        _ request: Result<URLRequest, any Error>, with handler: StubTraffic.Handler, for instance: UncheckedInstance
    ) async {
        do {
            let answer = try await StubAnswer.resolve(
                try request.get(), followingRedirects: !clientSupportsRedirectsAndChunks, with: handler)
            try await deliver(answer, to: instance)
        } catch {
            instance.report { $0.urlProtocol($1, didFailWithError: error) }
        }
    }

    /// Reports an answer to the client, or throws the error that should fail the request.
    private static func deliver(_ answer: StubAnswer, to instance: UncheckedInstance) async throws {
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
            let response = try httpResponse(
                for: answer.request, statusCode: statusCode, headers: ["Location": location.absoluteString])
            if RedirectPolicy.isFollowed(statusCode: statusCode) {
                let target = RedirectPolicy.redirected(answer.request, to: location, statusCode: statusCode)
                instance.report { $0.urlProtocol($1, wasRedirectedTo: target, redirectResponse: response) }
                // Following the redirect stops this load, which cancels the sleep. Finishing before
                // that would race with it and could end the task with the redirect response.
                try await Task.sleep(for: redirectRefusalDelay)
            }
            // This is the answer when a session delegate refuses the redirect or clients never follow it.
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

    /// How long a reported redirect may go unfollowed before the redirect response is delivered.
    ///
    /// URL loading does not tell a protocol that a delegate refused a redirect. It follows an
    /// accepted one within a millisecond, and holds back events while a delegate is still deciding.
    private static let redirectRefusalDelay: Duration = .milliseconds(200)

    #if canImport(FoundationNetworking)
        /// FoundationNetworking traps on a reported redirect and keeps only the last loaded chunk.
        static let clientSupportsRedirectsAndChunks = false
    #else
        /// The URL loading system follows reported redirects and accepts a body in several chunks.
        static let clientSupportsRedirectsAndChunks = true
    #endif

    static func httpResponse(
        for request: URLRequest, statusCode: Int, headers: [String: String]
    ) throws(URLError) -> HTTPURLResponse {
        guard
            let url = request.url,
            let response = HTTPURLResponse(
                url: url, statusCode: statusCode, httpVersion: "HTTP/1.1", headerFields: headers)
        else {
            throw URLError(.badServerResponse)
        }
        return response
    }
}
