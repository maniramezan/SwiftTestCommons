# Observing asynchronous state

Wait for state, streams, and suspended work with deadlines instead of fixed sleeps.

## Overview

### Wait for a condition

``waitUntil(timeout:pollInterval:isolation:operation:matching:)`` reads state until a
predicate accepts it, using a monotonic deadline. On timeout it throws
``ObservationTimeout``, whose ``ObservationTimeout/lastObservation`` shows what the state was.
The closures run in the caller's isolation, so a main-actor test can read a main-actor model.

```swift
import Testing
import SwiftTestCommons

@MainActor
final class Counter {
    var value = 0
}

@MainActor
@Test func counterReachesThree() async throws {
    let counter = Counter()
    Task { counter.value = 3 }
    let value = try await waitUntil(timeout: .seconds(2)) {
        counter.value
    } matching: {
        $0 == 3
    }
    #expect(value == 3)
}
```

When the state is a single Boolean, pass just the condition:
`try await waitUntil(timeout: .seconds(2)) { model.isLoaded }`. See
``waitUntil(timeout:pollInterval:isolation:_:)``.

Observations start one millisecond apart and back off to `pollInterval`, so fast changes are
seen quickly without polling slow ones hard. The operation must return promptly: the deadline is checked between observations and
cannot interrupt a closure that never returns. One observation is made even for a zero
timeout.

Prefer a change-driven wait when one fits; these wake on each change instead of polling:

- ``CallRecorder/waitForCalls(_:timeout:)``
- ``TestValueBox/waitForValue(timeout:matching:)``
- ``ScriptedResponder/waitForRequests(_:timeout:)``
- ``StubbedURLSession/waitForRequests(_:timeout:)``
- ``ManualClock/waitForSleepers(_:timeout:)``
- ``AsyncGate/waitForWaiters(_:timeout:)``

### Check that nothing happens

``expectStable(for:pollInterval:isolation:_:)`` passes only when a condition stays true for a
whole duration, and throws ``StabilityViolation`` at the first observation that fails. Keep the
duration short: the check always takes that long when it passes.

```swift
import Testing
import SwiftTestCommons

@Test func nothingIsSavedWithoutChanges() async throws {
    let saves = CallRecorder<Int>()
    try await expectStable(for: .milliseconds(20)) { saves.callCount == 0 }
}
```

When the code under test takes a clock, prefer a ``ManualClock``: advance it to just before the
deadline and check once, without waiting in real time.

### Drive observations with a test clock

Pass a clock to ``waitUntil(on:timeout:pollInterval:isolation:_:)`` or
``expectStable(on:for:pollInterval:isolation:_:)`` when the condition depends on elapsed time.
For example, check a cached value just before it expires and again at the expiry boundary.

```swift
import SwiftTestCommons
import Testing

@Test func `the cached value expires after one minute`() async throws {
    let clock = ImmediateClock()
    let expires = clock.now.advanced(by: .seconds(60))
    try await expectStable(on: clock, for: .seconds(59), pollInterval: .seconds(1)) {
        clock.now < expires
    }
    try await waitUntil(on: clock, timeout: .seconds(1), pollInterval: .seconds(1)) {
        clock.now >= expires
    }
    #expect(clock.now == expires)
}
```

``ImmediateClock`` skips delays and can reach the timeout before another task runs.
For work on another task, use a real deadline or drive a ``ManualClock`` from a separate task.
A manual timeout only expires when you advance the clock. Each advance triggers at most
one new observation per wait, even if it spans several polling intervals.

### Observe a stream

``observeStream(_:maxCount:timeout:until:)`` collects events from any sendable
`AsyncSequence` with both an event budget and a time budget, and reports why it stopped.

```swift
import Testing
import SwiftTestCommons

@Test func streamDeliversReady() async throws {
    let (stream, continuation) = AsyncStream.makeStream(of: String.self)
    continuation.yield("loading")
    continuation.yield("ready")

    let observation = try await observeStream(stream, maxCount: 10, timeout: .seconds(2)) { $0 == "ready" }
    #expect(observation.values == ["loading", "ready"])
    #expect(observation.end == .matched)
}
```

A timeout cancels iteration, which finishes an `AsyncStream` permanently. Observations that
stop by matching or reaching the limit leave the stream usable. A zero timeout consumes nothing
rather than looking once, because it could not abandon a pending element without finishing the stream.

### Hold work at a known point

``AsyncGate`` is a one-shot signal. Code under test, or a fake it calls, awaits the gate;
the test awaits ``AsyncGate/waitForWaiters(_:timeout:)`` to know the work has suspended,
asserts the in-between state, then opens the gate.

```swift
import Testing
import SwiftTestCommons

@Test func workWaitsForTheGate() async throws {
    let gate = AsyncGate()
    let finished = TestValueBox(false)
    let work = Task {
        try await gate.wait()
        finished.set(true)
    }

    try await gate.waitForWaiters(1)
    #expect(finished.get() == false)
    gate.open()
    try await work.value
    #expect(finished.get())
}
```

Cancelling a waiting task removes only that waiter and throws `CancellationError`.
