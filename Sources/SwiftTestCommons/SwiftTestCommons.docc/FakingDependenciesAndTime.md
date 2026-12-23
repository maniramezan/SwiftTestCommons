# Faking dependencies and time

Script dependency results, stub HTTP traffic per session, and control time without sleeping.

## Overview

### Script a dependency

``ScriptedResponder`` records every request and answers request *n* with outcome *n*.
Forward an injected closure or protocol method to ``ScriptedResponder/respond(to:)``.

```swift
import Testing
import SwiftTestCommons

@Test func scriptedFetchFailsThenSucceeds() async throws {
    let responder = ScriptedResponder<String, Int>([.failure(TestError()), .success(42)])
    let fetch: @Sendable (String) async throws -> Int = { try await responder.respond(to: $0) }

    await #expect(throws: TestError()) { try await fetch("item") }
    let value = try await fetch("item")
    #expect(value == 42)
    #expect(responder.requests == ["item", "item"])
}
```

This example checks the scripted failure and success explicitly. To test a consumer's
retry policy, inject `fetch` into that consumer and call its retrying operation. Retry
only errors the policy considers transient, and propagate cancellation and unexpected errors.

When every outcome succeeds, ``ScriptedResponder/init(responses:exhaustion:)`` takes plain
responses. ``ScriptedResponder/append(_:)`` extends the script during the test.

### Decide what happens after the script

``ScriptedResponder``, ``ScriptedValues``, and ``StubbedURLSession`` share one
``ExhaustionPolicy``. By default a call after the script fails with ``ScriptExhausted``, which is
distinct from anything you script, so an unexpected extra call cannot pass a test that expects a
scripted failure. Use ``ExhaustionPolicy/repeatLast`` to keep answering with the last value, or
``ExhaustionPolicy/returning(_:)`` and ``ExhaustionPolicy/throwing(_:)`` to choose a fallback:

```swift
import SwiftTestCommons

let responder = ScriptedResponder<String, Int>([.failure(TestError())], exhaustion: .returning(42))
```

### Observe in-flight state

Hold a specific request before it arrives:

```swift
import Testing
import SwiftTestCommons

@Test func checkInFlightState() async throws {
    let responder = ScriptedResponder<Int, String>(responses: ["done"])
    let gate = responder.hold(requestAt: 0)
    async let response = responder.respond(to: 1)

    try await responder.waitForRequests(1)
    // Assert loading state here; the request is recorded but not answered.
    gate.open()
    let result = try await response
    #expect(result == "done")
}
```

The `async let` child task is cancelled and awaited when its scope exits, including
when an observation times out or the test is cancelled.

### Stub HTTP responses

``withStubbedURLSession(outcomes:exhaustion:configuration:isolation:_:)`` runs a test against a
``StubbedURLSession``, whose requests are answered in process. Each stub routes only its own
requests, so parallel tests do not share responses. A ``StubOutcome`` is a response, a transport
failure, or a redirect.

```swift
import Foundation
#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif
import Testing
import SwiftTestCommons

@Test func checkStatusHandling() async throws {
    let url = try #require(URL(string: "https://example.test/status"))
    let outcomes: [StubOutcome] = [
        .failure(URLError(.timedOut)), .text("busy", statusCode: 503), .json(#"{"ok":true}"#),
    ]
    try await withStubbedURLSession(outcomes: outcomes) { stub in
        await #expect(throws: URLError.self) { try await stub.session.data(from: url) }
        let (_, busy) = try await stub.session.data(from: url)
        #expect((busy as? HTTPURLResponse)?.statusCode == 503)
        let (body, _) = try await stub.session.data(from: url)
        #expect(String(decoding: body, as: UTF8.self) == #"{"ok":true}"#)
        #expect(stub.requestCount == 3)
        #expect(stub.unexpectedRequests.isEmpty)
    }
}
```

Assert that ``StubbedURLSession/unexpectedRequests`` is empty. A request beyond the script fails,
but the code under test may catch that failure and hide it.

Use routes when requests arrive in an order the test does not control, and
``StubbedURLSession/decodedBodies(as:decoder:)`` to check what was sent:

```swift
import Foundation
#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif
import Testing
import SwiftTestCommons

struct Item: Codable, Equatable {
    let name: String
}

@Test func createsAnItem() async throws {
    let url = try #require(URL(string: "https://example.test/items"))
    let routes = [
        StubRoute("GET", "/items", .json("[]")),
        StubRoute("POST", "/items", .empty(statusCode: 201)),
    ]
    try await withStubbedURLSession(routes: routes) { stub in
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = try JSONEncoder().encode(Item(name: "first"))
        _ = try await stub.session.data(for: request)
        #expect(try stub.decodedBodies(as: Item.self) == [Item(name: "first")])
    }
}
```

A route's path must match exactly, including a trailing slash.

To compute an outcome from the request, pass a `handler`. For code that builds its own session,
or a test that needs a session delegate, create the session from
``StubbedURLSession/configuration`` and invalidate it before the stub ends.

On Linux, set headers and `httpBody` on the request itself; FoundationNetworking hides session
headers and upload-task bodies from the stub.

### Check what a redirect sends

``StubOutcome/redirect(to:statusCode:)`` prepares the next request by the rules of
`URLSession` on Apple platforms, so inspect ``StubbedURLSession/requests`` to see what reaches the
new location. An `Authorization` header set on the request does not survive a redirect:

```swift
import Foundation
#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif
import Testing
import SwiftTestCommons

@Test func credentialsAreNotForwarded() async throws {
    let url = try #require(URL(string: "https://example.test/download"))
    let mirror = try #require(URL(string: "https://mirror.example.test/file"))
    try await withStubbedURLSession(outcomes: [.redirect(to: mirror), .text("contents")]) { stub in
        var request = URLRequest(url: url)
        request.setValue("Bearer token", forHTTPHeaderField: "Authorization")
        _ = try await stub.session.data(for: request)
        #expect(stub.requests.map(\.url) == [url, mirror])
        #expect(stub.lastRequest?.value(forHTTPHeaderField: "Authorization") == nil)
    }
}
```

The stub is stricter in one way: it also removes a `Cookie` header set on the request when the redirect
leaves the origin. `URLSession` forwards that cookie, so a passing test does not prove that your app
withholds it; remove it in the app's redirect delegate. Values in `httpAdditionalHeaders` are sent to
every host. The case's documentation lists every rule and how Linux differs.

### Stream a response

``StubOutcome/stream(_:contentType:statusCode:)`` sends a body while the request runs, so a test
can check what a consumer did with one chunk before sending the next. Finish the stream with an
error to fail in the middle of the body.

```swift
import Foundation
import Testing
import SwiftTestCommons

@Test func eventsArriveOneByOne() async throws {
    let url = try #require(URL(string: "https://example.test/events"))
    let (chunks, sender) = AsyncThrowingStream<Data, any Error>.makeStream()
    let outcomes: [StubOutcome] = [.stream(chunks, contentType: "text/event-stream")]
    try await withStubbedURLSession(outcomes: outcomes) { stub in
        let lines = CallRecorder<String>()
        let reader = Task { [session = stub.session] in
            for try await line in try await session.bytes(from: url).0.lines { lines.record(line) }
        }
        sender.yield(Data("data: 1\n".utf8))
        try await lines.waitForCalls(1)
        sender.yield(Data("data: 2\n".utf8))
        sender.finish()
        try await reader.value
        #expect(lines.calls == ["data: 1", "data: 2"])
    }
}
```

FoundationNetworking has no `bytes(from:)`; on Linux the whole body arrives when the stream finishes.

### Hold an HTTP request in flight

The handler is asynchronous and runs in its own task, so it can wait. Await an ``AsyncGate``
to hold a request while the test checks loading state. Cancelling the session task cancels
the handler.

```swift
import Foundation
#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif
import Testing
import SwiftTestCommons

@Test func checkLoadingState() async throws {
    let url = try #require(URL(string: "https://example.test/slow"))
    let gate = AsyncGate()
    let handler: @Sendable (URLRequest) async throws -> StubOutcome = { _ in
        try await gate.wait()
        return .text("done")
    }
    try await withStubbedURLSession(handler: handler) { stub in
        let load = Task { [session = stub.session] in try await session.data(from: url).0 }
        try await stub.waitForRequests(1)
        // Assert loading state here; the request has arrived but has no response yet.
        gate.open()
        #expect(String(decoding: try await load.value, as: UTF8.self) == "done")
    }
}
```

Sleep on a ``ManualClock`` inside the handler to simulate latency deterministically.

### Share the session pool

Each live stub occupies one of ``StubbedURLSession/maxConcurrentSessions`` slots. Creating a
stub waits for a free slot, ten seconds by default, and then throws
``StubbedURLSession/PoolExhausted``. The scoped functions return a slot before they finish. When
you create a ``StubbedURLSession`` directly, keep it alive while its session is in use and end it
with ``StubbedURLSession/release()``.

### Control time

Inject ``ManualClock`` where code accepts `some Clock<Duration>`. Sleeps resume only
when the test advances time, so debounce and retry tests run instantly and deterministically.

```swift
import Testing
import SwiftTestCommons

@Test func checkDelayedWork() async throws {
    let clock = ManualClock()
    async let work: String = {
        try await clock.sleep(for: .seconds(30))
        return "fired"
    }()

    try await clock.waitForSleepers(1)
    clock.advance(by: .seconds(30))
    let result = try await work
    #expect(result == "fired")
}
```

Wait for the sleep to register with ``ManualClock/waitForSleepers(_:timeout:)`` before
advancing: advancing first does not wake a sleep that starts later. Cancelling a
sleeping task removes only that sleeper.

``ManualClock/advance(to:)`` moves to an instant instead of by a duration. Derive one from the
clock with `clock.now.advanced(by: .seconds(5))`, or measure from the clock's creation with
``ManualClock/Instant/init(offset:)``.

An advance moves time straight to its target. Code that wakes and sleeps again, such as a
retry or polling loop, measures its next deadline from the new time, so advancing five
seconds runs one iteration of a one-second loop, not five. Step through each iteration with
``ManualClock/advance(by:steps:waitingForSleepers:timeout:)``, which waits for the sleeper
before every step:

```swift
import Testing
import SwiftTestCommons

@Test func checkPollingLoop() async throws {
    let clock = ManualClock()
    let ticks = TestValueBox(0)
    let poller = Task {
        for _ in 0..<3 {
            try await clock.sleep(for: .seconds(1))
            ticks.withValue { $0 += 1 }
        }
    }

    try await clock.advance(by: .seconds(1), steps: 3)
    try await poller.value
    #expect(ticks.get() == 3)
}
```

When the delays are not known in advance, such as an exponential backoff, call
``ManualClock/advanceToNextSleeper()`` once per iteration. It moves to the earliest
``ManualClock/nextDeadline`` and returns how much time passed.

### Skip time entirely

Use ``ImmediateClock`` when the test does not look at the moments in between. Its sleeps finish
at once, and its time still moves forward, so the total delay can be checked:

```swift
import Testing
import SwiftTestCommons

@Test func backoffTotalsSevenSeconds() async throws {
    let clock = ImmediateClock()
    for delay in [1, 2, 4] {
        try await clock.sleep(for: .seconds(delay))
    }
    #expect(clock.now.offset == .seconds(7))
}
```

### Keep dates on the same timeline

Code that reads the current date through a closure can follow either clock. Inject
``ManualClock/dateProvider(startingAt:)`` or ``ImmediateClock/dateProvider(startingAt:)``:

```swift
import Foundation
import SwiftTestCommons

let clock = ManualClock()
let now = clock.dateProvider(startingAt: Date(timeIntervalSince1970: 0))
clock.advance(by: .seconds(90))
assert(now() == Date(timeIntervalSince1970: 90))
```
