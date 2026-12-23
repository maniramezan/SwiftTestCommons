# Recording dependency calls

Capture arguments and callback state from asynchronous and synchronous dependencies.

## Overview

### Record arguments

``CallRecorder`` stores any `Sendable` value. Recording is synchronous, so one recorder serves
`async` dependencies, synchronous closures, and delegate callbacks.

```swift
import SwiftTestCommons

func checkRecordedCalls() async {
    let recorder = CallRecorder<String>()
    let load: @Sendable (String) async -> Void = { recorder.record($0) }
    let onEvent: @Sendable (String) -> Void = { recorder.record($0) }

    await load("first")
    onEvent("second")
    assert(recorder.calls == ["first", "second"])
    assert(recorder.callCount == 2)
    assert(recorder.lastCall == "second")
}
```

``CallRecorder/calls`` is a snapshot and does not wait for pending work. Sequential calls
preserve their order; concurrent tasks are recorded in arrival order, which can differ between
runs. Assert counts or unordered contents unless the operation under test guarantees an order.

### Wait for calls and start over

When the code under test calls the dependency from its own task, wait for the calls with
``CallRecorder/waitForCalls(_:timeout:)``. It wakes when a call is recorded and returns the
history. ``CallRecorder/reset()`` clears the history between phases of one test.

```swift
import Testing
import SwiftTestCommons

@Test func savesOncePerChange() async throws {
    let saves = CallRecorder<Int>()
    Task { saves.record(1) }
    #expect(try await saves.waitForCalls(1) == [1])

    saves.reset()
    Task { saves.record(2) }
    #expect(try await saves.waitForCalls(1) == [2])
}
```

``ScriptedResponder`` and ``StubbedURLSession`` name the same operations after requests:
``ScriptedResponder/requests``, ``ScriptedResponder/requestCount``,
``ScriptedResponder/lastRequest``, ``ScriptedResponder/waitForRequests(_:timeout:)``, and
``ScriptedResponder/reset()``.

### Track one current value

Use ``TestValueBox`` when only the current state matters, not its history. It protects
a `Sendable` value with a mutex and can be captured by `@Sendable` closures.

```swift
import SwiftTestCommons

func checkProgress() async throws {
    let progress = TestValueBox(0.0)
    let onProgress: @Sendable (Double) -> Void = { progress.set($0) }
    Task { onProgress(1) }
    try await progress.waitForValue { $0 == 1 }
}
```

Use ``TestValueBox/withValue(_:)`` to read and modify in one critical section.
Calling ``TestValueBox/get()`` and then ``TestValueBox/set(_:)`` separately allows another
callback to update the value between those operations and can lose an increment.

The mutation closure runs synchronously. Keep it short, do not suspend, and do not
call a method on the same box from inside it: the mutex is not recursive. Throwing
releases the lock but does not roll back mutations already made. The generic
`Sendable` constraint prevents using an unprotected mutable reference as the state.

### Exercise failure paths

``TestError`` is a lightweight error for tests that do not depend on a domain-specific type.
Errors compare equal when their identifiers match, so give each scripted failure its own
identifier when the test must tell them apart: `TestError("first")`, `TestError("second")`.
Use an application error when its associated values are part of the behavior being tested.
