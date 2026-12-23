import Foundation
import Testing
import SwiftTestCommons

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

@MainActor
struct WithStubbedURLSessionTests {
    /// Proves the body stays in the caller's isolation and may return non-sendable values.
    private final class Model {
        var body = ""
    }

    @Test func `the body runs in the caller's isolation and can return a non-sendable value`() async throws {
        let url = try #require(URL(string: "https://example.test/items"))
        let model = Model()
        let returned = try await withStubbedURLSession(outcomes: [.text("done")]) { stub in
            let (data, _) = try await stub.session.data(from: url)
            model.body = String(decoding: data, as: UTF8.self)
            return model
        }
        #expect(returned === model)
        #expect(model.body == "done")
    }

    @Test func `a throwing body ends the stub and cancels its requests`() async throws {
        let url = try #require(URL(string: "https://example.test/items"))
        let gate = AsyncGate()
        let loads = TestValueBox<Task<Data, any Error>?>(nil)
        await #expect(throws: TestError("body")) {
            try await withStubbedURLSession(
                handler: { _ in
                    try await gate.wait()
                    return .empty()
                }
            ) { stub in
                loads.set(Task { [session = stub.session] in try await session.data(from: url).0 })
                try await stub.waitForRequests(1)
                throw TestError("body")
            }
        }
        let error = await #expect(throws: URLError.self) { try await loads.get()?.value }
        #expect(error?.code == .cancelled)
    }

    @Test func `the scoped form answers from routes`() async throws {
        let url = try #require(URL(string: "https://example.test/items"))
        let status = try await withStubbedURLSession(routes: [StubRoute("/items", .empty())]) { stub in
            (try await stub.session.data(from: url).1 as? HTTPURLResponse)?.statusCode
        }
        #expect(status == 204)
    }
}
