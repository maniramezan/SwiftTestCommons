import Testing
import SwiftTestCommons

struct ScriptedResponderTests {
    @Test func `requests are answered in order and recorded, even after the script runs out`() async throws {
        let responder = ScriptedResponder<String, Int>([.success(1), .failure(TestError())])
        #expect(responder.lastRequest == nil)
        #expect(try await responder.respond(to: "a") == 1)
        await #expect(throws: TestError()) { try await responder.respond(to: "b") }
        await #expect(throws: ScriptExhausted(scriptedCount: 2, callIndex: 2)) {
            try await responder.respond(to: "c")
        }
        #expect(responder.requests == ["a", "b", "c"])
        #expect(responder.requestCount == 3)
        #expect(responder.lastRequest == "c")
    }

    @Test func `the exhaustion policy answers requests after the script ends`() async throws {
        let returning = ScriptedResponder<Int, String>([], exhaustion: .returning("default"))
        #expect(try await returning.respond(to: 1) == "default")
        #expect(try await returning.respond(to: 2) == "default")
        let throwing = ScriptedResponder<Int, String>(
            responses: ["only"], exhaustion: .throwing(TestError("offline")))
        #expect(try await throwing.respond(to: 1) == "only")
        await #expect(throws: TestError("offline")) { try await throwing.respond(to: 2) }
        let repeating = ScriptedResponder<Int, String>(responses: ["again"], exhaustion: .repeatLast)
        #expect(try await repeating.respond(to: 1) == "again")
        #expect(try await repeating.respond(to: 2) == "again")
    }

    @Test func `a held request keeps its own outcome while later requests are answered`() async throws {
        let responder = ScriptedResponder<String, Int>(responses: [0, 1])
        let gate = responder.hold(requestAt: 0)
        #expect(responder.hold(requestAt: 0) === gate)
        let first = Task { try await responder.respond(to: "first") }
        try await responder.waitForRequests(1)
        #expect(try await responder.respond(to: "second") == 1)
        gate.open()
        #expect(try await first.value == 0)
        #expect(responder.requests == ["first", "second"])
    }

    @Test func `an outcome appended while a request is held answers that request`() async throws {
        let responder = ScriptedResponder<String, Int>([])
        let gate = responder.hold(requestAt: 0)
        let held = Task { try await responder.respond(to: "held") }
        try await responder.waitForRequests(1)
        responder.append(.success(7))
        gate.open()
        #expect(try await held.value == 7)
        responder.append(.failure(TestError("appended")))
        await #expect(throws: TestError("appended")) { try await responder.respond(to: "next") }
    }

    @Test func `a reset clears requests and holds but continues the script`() async throws {
        let responder = ScriptedResponder<String, Int>(responses: [1, 2])
        let gate = responder.hold(requestAt: 0)
        let held = Task { try await responder.respond(to: "before") }
        try await responder.waitForRequests(1)
        try await gate.waitForWaiters(1)
        responder.reset()
        #expect(responder.requests.isEmpty)
        // The forgotten hold does not catch the new request zero.
        #expect(try await responder.respond(to: "after") == 2)
        #expect(responder.requests == ["after"])
        gate.open()
        #expect(try await held.value == 1)
    }

    @Test func `cancelling a held request throws a cancellation error`() async throws {
        let responder = ScriptedResponder<Int, Int>(responses: [0])
        let gate = responder.hold(requestAt: 0)
        let request = Task { try await responder.respond(to: 7) }
        try await gate.waitForWaiters(1)
        request.cancel()
        await #expect(throws: CancellationError.self) { try await request.value }
    }

    @Test func `a held request in a child task is cancelled when its parent scope throws`() async throws {
        let responder = ScriptedResponder<Int, Int>(responses: [0])
        let gate = responder.hold(requestAt: 0)
        func observe() async throws {
            async let _ = responder.respond(to: 7)
            try await responder.waitForRequests(1)
            throw TestError()
        }

        await #expect(throws: TestError()) { try await observe() }
        #expect(gate.waiterCount == 0)
    }

    @Test func `waiting for requests that never arrive times out`() async {
        let responder = ScriptedResponder<Int, Int>([])
        await #expect(throws: ObservationTimeout<[Int]>.self) {
            try await responder.waitForRequests(1, timeout: .milliseconds(10))
        }
    }
}
