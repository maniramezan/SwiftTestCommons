import Testing

@testable import SwiftTestCommons

struct ChangeSignalTests {
    @Test func `a zero timeout evaluates a failing predicate just once`() async {
        let reads = TestValueBox(0)
        await #expect(throws: ObservationTimeout(lastObservation: 1)) {
            try await ChangeSignal().observe(
                timeout: .zero,
                operation: {
                    reads.withValue { count in
                        count += 1
                        return count
                    }
                },
                matching: { _ in false })
        }
        #expect(reads.get() == 1)
    }

    @Test func `cancellation during a matching read wins over success`() async {
        let waiting = Task {
            try await ChangeSignal().observe(
                timeout: .zero,
                operation: {
                    withUnsafeCurrentTask { $0?.cancel() }
                    return true
                },
                matching: { $0 })
        }
        await #expect(throws: CancellationError.self) { try await waiting.value }
    }

    @Test func `a change made before waiting is not missed`() async throws {
        let signal = ChangeSignal()
        let observed = signal.generation
        signal.notify()
        #expect(try await signal.wait(since: observed, timeout: .seconds(5)))
        #expect(signal.waiterCount == 0)
    }

    @Test func `a waiter wakes on the next change`() async throws {
        let signal = ChangeSignal()
        let observed = signal.generation
        let waiting = Task { try await signal.wait(since: observed, timeout: .seconds(5)) }
        try await waitUntil(timeout: .seconds(30)) { signal.waiterCount == 1 }
        signal.notify()
        #expect(try await waiting.value)
    }

    @Test func `a wait without a change returns false at the timeout`() async throws {
        let signal = ChangeSignal()
        #expect(try await signal.wait(since: signal.generation, timeout: .zero) == false)
        #expect(try await signal.wait(since: signal.generation, timeout: .milliseconds(10)) == false)
        #expect(signal.waiterCount == 0)
    }

    @Test func `cancelling a waiting task throws and removes its waiter`() async throws {
        let signal = ChangeSignal()
        let waiting = Task { try await signal.wait(since: signal.generation, timeout: .seconds(30)) }
        try await waitUntil(timeout: .seconds(30)) { signal.waiterCount == 1 }
        waiting.cancel()
        await #expect(throws: CancellationError.self) { try await waiting.value }
        #expect(signal.waiterCount == 0)
    }

    @Test func `observing returns the matching value after a change and times out without one`() async throws {
        let signal = ChangeSignal()
        let value = TestValueBox(0)
        await #expect(throws: ObservationTimeout<Int>.self) {
            try await signal.observe(timeout: .milliseconds(10), operation: { value.get() }, matching: { $0 > 0 })
        }
        let waiting = Task {
            try await signal.observe(timeout: .seconds(5), operation: { value.get() }, matching: { $0 == 2 })
        }
        value.set(1)
        signal.notify()
        value.set(2)
        signal.notify()
        #expect(try await waiting.value == 2)
    }

    @Test func `a change without a notification is caught by the final read at the deadline`() async throws {
        let signal = ChangeSignal()
        let reads = TestValueBox(0)
        let value = try await signal.observe(
            timeout: .milliseconds(10),
            operation: {
                reads.withValue { count in
                    count += 1
                    return count
                }
            },
            matching: { $0 >= 2 })
        #expect(value == 2)
    }

    @Test func `a wait in a cancelled task throws without registering a waiter`() async {
        let signal = ChangeSignal()
        let waiting = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await signal.wait(since: signal.generation, timeout: .seconds(30))
        }
        await #expect(throws: CancellationError.self) { try await waiting.value }
        #expect(signal.waiterCount == 0)
    }
}
