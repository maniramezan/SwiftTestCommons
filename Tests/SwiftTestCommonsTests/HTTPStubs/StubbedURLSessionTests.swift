import Foundation
import Testing

@testable import SwiftTestCommons

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

// Serialized because one test claims every slot while others need several at once.
@Suite(.serialized)
struct StubbedURLSessionTests {
    private struct Item: Codable, Equatable {
        let id: Int
    }

    private let url: URL

    init() throws {
        url = try #require(URL(string: "https://example.test/items?page=1"))
    }

    @Test func `scripted responses and failures answer requests in order`() async throws {
        let outcomes: [StubOutcome] = [
            .json(#"{"id":1}"#), .failure(URLError(.timedOut)), .text("busy", statusCode: 503),
        ]
        try await withStubbedURLSession(outcomes: outcomes) { stub in
            #expect(stub.lastRequest == nil)
            let (first, firstResponse) = try await stub.session.data(from: url)
            #expect(String(decoding: first, as: UTF8.self) == #"{"id":1}"#)
            let http = try #require(firstResponse as? HTTPURLResponse)
            #expect(http.statusCode == 200)
            #expect(http.value(forHTTPHeaderField: "Content-Type") == "application/json")
            let error = await #expect(throws: URLError.self) { try await stub.session.data(from: url) }
            #expect(error?.code == .timedOut)
            let (third, thirdResponse) = try await stub.session.data(from: url)
            #expect(String(decoding: third, as: UTF8.self) == "busy")
            #expect((thirdResponse as? HTTPURLResponse)?.statusCode == 503)
            #expect(stub.requestCount == 3)
            #expect(stub.lastRequest?.url == url)
            #expect(stub.unexpectedRequests.isEmpty)
        }
    }

    @Test func `a request beyond the script fails and is recorded as unexpected until a reset`() async throws {
        try await withStubbedURLSession(outcomes: [.empty()]) { stub in
            _ = try await stub.session.data(from: url)
            let extra = try #require(URL(string: "https://example.test/extra"))
            // A scripted transport failure is a URLError; running out of script is not.
            await #expect {
                try await stub.session.data(from: extra)
            } throws: { error in
                !(error is URLError)
            }
            #expect(stub.unexpectedRequests.map(\.url) == [extra])
            #expect(stub.requestCount == 2)
            stub.reset()
            #expect(stub.requests.isEmpty)
            #expect(stub.unexpectedRequests.isEmpty)
        }
    }

    @Test func `fallback and repeating policies answer requests after the script ends`() async throws {
        try await withStubbedURLSession(outcomes: [], exhaustion: .fallback(.empty())) { stub in
            let (data, response) = try await stub.session.data(from: url)
            #expect(data.isEmpty)
            #expect((response as? HTTPURLResponse)?.statusCode == 204)
            #expect(stub.unexpectedRequests.isEmpty)
        }
        try await withStubbedURLSession(outcomes: [.text("again")], exhaustion: .repeatLast) { stub in
            for _ in 0..<2 {
                let (data, _) = try await stub.session.data(from: url)
                #expect(String(decoding: data, as: UTF8.self) == "again")
            }
        }
    }

    @Test func `routes answer by method and path, and an unmatched request is unexpected`() async throws {
        let routes = [
            StubRoute("POST", "/items", .json(#"{"id":2}"#, statusCode: 201)),
            StubRoute("/items", .json("[]")),
        ]
        try await withStubbedURLSession(routes: routes) { stub in
            let (listed, _) = try await stub.session.data(from: url)
            #expect(String(decoding: listed, as: UTF8.self) == "[]")
            var creation = URLRequest(url: url)
            creation.httpMethod = "POST"
            let (_, created) = try await stub.session.data(for: creation)
            #expect((created as? HTTPURLResponse)?.statusCode == 201)
            #expect(stub.unexpectedRequests.isEmpty)
            let other = try #require(URL(string: "https://example.test/other"))
            await #expect(throws: (any Error).self) { try await stub.session.data(from: other) }
            #expect(stub.unexpectedRequests.map(\.url) == [other])
        }
    }

    @Test func `an unmatched outcome answers other requests without marking them unexpected`() async throws {
        try await withStubbedURLSession(routes: [], unmatched: .empty(statusCode: 404)) { stub in
            let (_, response) = try await stub.session.data(from: url)
            #expect((response as? HTTPURLResponse)?.statusCode == 404)
            #expect(stub.unexpectedRequests.isEmpty)
        }
    }

    @Test func `the unmatched request error names the method and the exact path`() async throws {
        let traffic = StubTraffic(.routes([], unmatched: nil))
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        let error = await #expect(throws: StubbedURLSession.UnmatchedRequest.self) {
            try await traffic.answer(request)
        }
        #expect(error?.method == "PUT")
        #expect(error?.path == "/items")
        let slash = URLRequest(url: try #require(URL(string: "https://example.test/items/")))
        let unmatched = await #expect(throws: StubbedURLSession.UnmatchedRequest.self) {
            try await traffic.answer(slash)
        }
        #expect(unmatched?.path == "/items/")
    }

    @Test func `a 307 redirect is followed with its method and body, and both requests are recorded`() async throws {
        let target = try #require(URL(string: "https://example.test/moved"))
        let outcomes: [StubOutcome] = [.redirect(to: target, statusCode: 307), .text("arrived")]
        try await withStubbedURLSession(outcomes: outcomes) { stub in
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.httpBody = Data("payload".utf8)
            let (data, response) = try await stub.session.data(for: request)
            #expect(String(decoding: data, as: UTF8.self) == "arrived")
            #expect(response.url == target)
            #expect(stub.requests.map(\.url) == [url, target])
            #expect(stub.requests.map(\.httpMethod) == ["POST", "POST"])
            #expect(stub.lastRequest?.httpBody == Data("payload".utf8))
        }
    }

    #if !canImport(FoundationNetworking)
        private final class RefusesRedirects: NSObject, URLSessionTaskDelegate {
            func urlSession(
                _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                newRequest request: URLRequest
            ) async -> URLRequest? {
                nil
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `a delegate that refuses a redirect receives the redirect response`() async throws {
            let target = try #require(URL(string: "https://example.test/moved"))
            try await withStubbedURLSession(outcomes: [.redirect(to: target)]) { stub in
                let (_, response) = try await stub.session.data(from: url, delegate: RefusesRedirects())
                #expect((response as? HTTPURLResponse)?.statusCode == 302)
                #expect(stub.requestCount == 1)
            }
        }

        private final class ReceivesChunks: NSObject, URLSessionDataDelegate {
            let received = CallRecorder<Data>()
            let failure = TestValueBox<URLError.Code?>(nil)
            let finished = AsyncGate()

            func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
                received.record(data)
            }

            func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
                failure.set((error as? URLError)?.code)
                finished.open()
            }
        }

        // Also covers sessions a client creates from the stub's configuration.
        @Test(.timeLimit(.minutes(1)))
        func `streamed chunks arrive one by one in a session made from the stub's configuration`() async throws {
            let (chunks, sender) = AsyncThrowingStream<Data, any Error>.makeStream()
            try await withStubbedURLSession(outcomes: [.stream(chunks, contentType: "text/event-stream")]) { stub in
                let delegate = ReceivesChunks()
                let session = URLSession(configuration: stub.configuration, delegate: delegate, delegateQueue: nil)
                defer { session.invalidateAndCancel() }
                session.dataTask(with: url).resume()
                sender.yield(Data())
                for index in 1...3 {
                    sender.yield(Data("data: \(index)\n\n".utf8))
                    let received = try await delegate.received.waitForCalls(index, timeout: .seconds(30))
                    #expect(received.last == Data("data: \(index)\n\n".utf8))
                }
                #expect(!delegate.finished.isOpen)
                sender.finish()
                try await delegate.finished.wait()
                #expect(delegate.received.callCount == 3)
                #expect(stub.requestCount == 1)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `cancelling a streamed response ends the stream and delivers no more chunks`() async throws {
            let (chunks, sender) = AsyncThrowingStream<Data, any Error>.makeStream()
            let terminated = AsyncGate()
            sender.onTermination = { _ in terminated.open() }
            try await withStubbedURLSession(outcomes: [.stream(chunks, contentType: "text/event-stream")]) { stub in
                let delegate = ReceivesChunks()
                let session = URLSession(configuration: stub.configuration, delegate: delegate, delegateQueue: nil)
                defer { session.invalidateAndCancel() }
                let task = session.dataTask(with: url)
                task.resume()
                sender.yield(Data("first".utf8))
                try await delegate.received.waitForCalls(1, timeout: .seconds(30))
                task.cancel()
                try await delegate.finished.wait()
                #expect(delegate.failure.get() == .cancelled)
                // The stub stopped reading, so the test's side of the stream learns of it too.
                try await terminated.wait()
                sender.yield(Data("second".utf8))
                #expect(delegate.received.calls == [Data("first".utf8)])
            }
        }
    #endif

    @Test func `a streamed body arrives completely, or fails with the stream's error`() async throws {
        let (chunks, sender) = AsyncThrowingStream<Data, any Error>.makeStream()
        let (broken, breaker) = AsyncThrowingStream<Data, any Error>.makeStream()
        for chunk in ["one", "two"] { sender.yield(Data(chunk.utf8)) }
        sender.finish()
        breaker.yield(Data("partial".utf8))
        breaker.finish(throwing: URLError(.networkConnectionLost))
        try await withStubbedURLSession(outcomes: [
            .stream(chunks, contentType: "text/event-stream"), .stream(broken, contentType: "text/event-stream"),
        ]) { stub in
            let (data, response) = try await stub.session.data(from: url)
            #expect(String(decoding: data, as: UTF8.self) == "onetwo")
            let http = try #require(response as? HTTPURLResponse)
            #expect(http.value(forHTTPHeaderField: "Content-Type") == "text/event-stream")
            let error = await #expect(throws: URLError.self) { try await stub.session.data(from: url) }
            #expect(error?.code == .networkConnectionLost)
        }
    }

    @Test func `a chunked body arrives completely`() async throws {
        let chunks = [Data("one".utf8), Data("two".utf8)]
        try await withStubbedURLSession(outcomes: [.chunks(chunks, contentType: "text/plain")]) { stub in
            let (data, _) = try await stub.session.data(from: url)
            #expect(String(decoding: data, as: UTF8.self) == "onetwo")
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `a full pool throws after the wait and gives a released slot to a waiting stub`() async throws {
        var stubs: [StubbedURLSession] = []
        while stubs.count < StubbedURLSession.maxConcurrentSessions {
            stubs.append(try await StubbedURLSession(outcomes: []))
        }
        await #expect(throws: StubbedURLSession.PoolExhausted.self) {
            try await StubbedURLSession(outcomes: [], waitingForSlotUpTo: .milliseconds(10))
        }
        let waiting = Task {
            try await StubbedURLSession(waitingForSlotUpTo: .seconds(30)) { _ in .text("waited") }
        }
        stubs.removeFirst().invalidate()
        let waited = try await waiting.value
        let (data, _) = try await waited.session.data(from: url)
        #expect(String(decoding: data, as: UTF8.self) == "waited")
        await waited.release()
        for stub in stubs { await stub.release() }
    }

    @Test func `recorded requests keep their method, headers, and decodable bodies`() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpAdditionalHeaders = ["X-Client": "tests"]
        try await withStubbedURLSession(
            configuration: configuration, handler: { .text($0.httpMethod ?? "") }
        ) { stub in
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("Bearer token", forHTTPHeaderField: "Authorization")
            request.httpBody = try JSONEncoder().encode(Item(id: 3))
            _ = try await stub.session.data(for: request)
            _ = try await stub.session.data(from: url)
            let recorded = try #require(stub.requests.first)
            #expect(recorded.httpMethod == "POST")
            #expect(recorded.value(forHTTPHeaderField: "Authorization") == "Bearer token")
            #expect(try stub.decodedBodies(as: Item.self) == [Item(id: 3)])
            #expect(throws: DecodingError.self) { try stub.decodedBodies(as: [String].self) }
            #if !canImport(FoundationNetworking)
                // FoundationNetworking does not expose session-level headers to custom protocols.
                #expect(recorded.value(forHTTPHeaderField: "X-Client") == "tests")
            #endif
        }
        #expect(!(configuration.protocolClasses ?? []).contains { $0 is StubURLProtocol.Type })
    }

    #if !canImport(FoundationNetworking)
        // FoundationNetworking keeps upload-task bodies on the task, out of custom protocols' reach.
        @Test func `the body of an upload task is recorded`() async throws {
            try await withStubbedURLSession(outcomes: [.empty()]) { stub in
                var request = URLRequest(url: url)
                request.httpMethod = "PUT"
                _ = try await stub.session.upload(for: request, from: Data("payload".utf8))
                #expect(stub.lastRequest?.httpBody == Data("payload".utf8))
            }
        }

        @Test func `a request with an unreadable body stream fails and is not recorded`() async throws {
            try await withStubbedURLSession(outcomes: [.empty()]) { stub in
                var request = URLRequest(url: url)
                request.httpMethod = "PUT"
                request.httpBodyStream = InputStream(fileAtPath: "/nonexistent/example.bin")
                await #expect(throws: URLError.self) { try await stub.session.data(for: request) }
                #expect(stub.requests.isEmpty)
            }
        }
    #endif

    @Test func `an error thrown by the handler fails the request without marking it unexpected`() async throws {
        try await withStubbedURLSession(handler: { _ in throw URLError(.timedOut) }) { stub in
            let error = await #expect(throws: URLError.self) { try await stub.session.data(from: url) }
            #expect(error?.code == .timedOut)
            #expect(stub.unexpectedRequests.isEmpty)
        }
    }

    @Test func `concurrent stubs answer and record only their own requests`() async throws {
        var stubs: [StubbedURLSession] = []
        for index in 0..<8 {
            stubs.append(try await StubbedURLSession(outcomes: [.text("\(index)")]))
        }
        let bodies = try await withThrowingTaskGroup(of: (Int, String).self) { group in
            for (index, stub) in stubs.enumerated() {
                group.addTask { [url] in
                    let (data, _) = try await stub.session.data(from: url)
                    return (index, String(decoding: data, as: UTF8.self))
                }
            }
            return try await group.reduce(into: [Int: String]()) { $0[$1.0] = $1.1 }
        }
        #expect(bodies == Dictionary(uniqueKeysWithValues: (0..<8).map { ($0, "\($0)") }))
        #expect(stubs.allSatisfy { $0.requestCount == 1 })
        for stub in stubs { await stub.release() }
    }

    @Test(arguments: [false, true])
    func `ending a stub cancels its session's tasks before another stub reuses the slot`(
        explicitlyInvalidate: Bool
    ) async throws {
        var first: StubbedURLSession? = try await StubbedURLSession(outcomes: [.text("first")])
        let session = try #require(first?.session)
        let failure = CallRecorder<URLError.Code?>()
        let task = session.dataTask(with: url) { _, _, error in
            failure.record((error as? URLError)?.code)
        }
        if explicitlyInvalidate {
            first?.invalidate()
        }
        first = nil

        let second = try await StubbedURLSession(outcomes: [.text("second")])
        task.resume()
        #expect(try await failure.waitForCalls(1, timeout: .seconds(30)) == [.cancelled])
        #expect(second.requests.isEmpty)
        let (data, _) = try await second.session.data(from: url)
        #expect(String(decoding: data, as: UTF8.self) == "second")
        await second.release()
        await second.release()
    }

    @Test func `an asynchronous handler can hold a request in flight`() async throws {
        let gate = AsyncGate()
        let handler: @Sendable (URLRequest) async throws -> StubOutcome = { _ in
            try await gate.wait()
            return .text("released")
        }
        try await withStubbedURLSession(handler: handler) { stub in
            let response = Task { [url, session = stub.session] in try await session.data(from: url) }
            #expect(try await stub.waitForRequests(1).first?.url == url)
            try await gate.waitForWaiters(1)
            gate.open()
            let (data, _) = try await response.value
            #expect(String(decoding: data, as: UTF8.self) == "released")
        }
    }

    @Test func `cancelling a request cancels its handler`() async throws {
        let gate = AsyncGate()
        let cancelled = AsyncGate()
        let handler: @Sendable (URLRequest) async throws -> StubOutcome = { _ in
            do {
                try await gate.wait()
            } catch {
                cancelled.open()
                throw error
            }
            return .empty()
        }
        try await withStubbedURLSession(handler: handler) { stub in
            let response = Task { [url, session = stub.session] in try await session.data(from: url) }
            try await gate.waitForWaiters(1)
            response.cancel()
            await #expect(throws: (any Error).self) { try await response.value }
            try await cancelled.wait()
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `cancellation racing with delivery ends in the full body or a cancelled error`() async throws {
        try await withStubbedURLSession(outcomes: [], exhaustion: .fallback(.text("done"))) { stub in
            await withTaskGroup(of: Void.self) { group in
                for _ in 0..<200 {
                    group.addTask { [url, session = stub.session] in
                        let load = Task { try await session.data(from: url) }
                        await Task.yield()
                        load.cancel()
                        switch await load.result {
                        case .success(let (data, _)): #expect(data == Data("done".utf8))
                        case .failure(let error): #expect((error as? URLError)?.code == .cancelled)
                        }
                    }
                }
            }
        }
    }

    @Test func `waiting for requests that never arrive times out`() async throws {
        try await withStubbedURLSession(outcomes: []) { stub in
            _ = await #expect(throws: ObservationTimeout<[URLRequest]>.self) {
                try await stub.waitForRequests(1, timeout: .milliseconds(10))
            }
        }
    }
}
