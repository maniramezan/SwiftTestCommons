import Foundation
import Testing

import SwiftTestCommons

struct WaitUntilTests {
    @Test func `the Boolean overload measures time on the supplied clock`() async throws {
        let clock = ImmediateClock()
        try await waitUntil(on: clock, timeout: .milliseconds(7)) {
            clock.now.offset >= .milliseconds(7)
        }
        #expect(clock.now.offset == .milliseconds(7))
    }

    @Test func `a timeout carries the last observation`() async {
        let timeout = await #expect(throws: ObservationTimeout<Int>.self) {
            try await waitUntil(timeout: .zero, operation: { 42 }, matching: { $0 == 0 })
        }
        #expect(timeout?.lastObservation == 42)
    }

    @MainActor
    private final class Model {
        var count = 0
    }

    @MainActor
    @Test func `closures can read non-sendable state in the caller's isolation`() async throws {
        let model = Model()
        Task { @MainActor in model.count = 3 }
        let count = try await waitUntil(timeout: .seconds(5), pollInterval: .milliseconds(1)) {
            model.count
        } matching: {
            $0 == 3
        }
        #expect(count == 3)
        try await waitUntil(timeout: .seconds(5)) { model.count == 3 }
    }

    @Test func `delays double up to the poll interval and the last observation lands on the deadline`() async {
        let clock = ImmediateClock()
        let offsets = TestValueBox<[Duration]>([])
        let timeout = await #expect(throws: ObservationTimeout<Int>.self) {
            try await waitUntil(
                on: clock, timeout: .milliseconds(50), pollInterval: .milliseconds(10), isolation: #isolation,
                operation: {
                    offsets.withValue { observed in
                        observed.append(clock.now.offset)
                        return observed.count
                    }
                }, matching: { _ in false })
        }
        // Delays double from one millisecond, stop growing at the poll interval, and the
        // last one is cut short so the final observation lands on the deadline.
        #expect(offsets.get() == [0, 1, 3, 7, 15, 25, 35, 45, 50].map(Duration.milliseconds))
        #expect(timeout?.lastObservation == 9)
    }

    @Test func `a poll interval shorter than the first delay is used for every delay`() async {
        let clock = ImmediateClock()
        let offsets = TestValueBox<[Duration]>([])
        await #expect(throws: ObservationTimeout<Bool>.self) {
            try await waitUntil(
                on: clock, timeout: .microseconds(1500), pollInterval: .microseconds(500), isolation: #isolation,
                operation: {
                    offsets.withValue { $0.append(clock.now.offset) }
                    return false
                }, matching: { $0 })
        }
        #expect(offsets.get() == [0, 500, 1000, 1500].map(Duration.microseconds))
    }

    @Test func `the wait returns the first later observation that matches`() async throws {
        let clock = ImmediateClock()
        let reads = TestValueBox(0)
        let value = try await waitUntil(
            on: clock, timeout: .seconds(1), pollInterval: .milliseconds(10), isolation: #isolation,
            operation: {
                reads.withValue { count in
                    count += 1
                    return count
                }
            }, matching: { $0 == 4 })
        #expect(value == 4)
        // Three delays passed before the fourth observation: 1, 2, and 4 milliseconds.
        #expect(clock.now.offset == .milliseconds(7))
    }

    @Test func `errors thrown by the operation or condition propagate unchanged`() async {
        await #expect(throws: TestError("read")) {
            try await waitUntil(timeout: .seconds(5)) {
                throw TestError("read")
            } matching: { (_: Int) in
                true
            }
        }
        await #expect(throws: TestError("condition")) {
            try await waitUntil(timeout: .seconds(5)) { throw TestError("condition") }
        }
    }

    @Test func `cancelling the task ends a wait that is between observations`() async throws {
        let clock = ManualClock()
        let waiting = Task {
            try await waitUntil(
                on: clock, timeout: .seconds(60), pollInterval: .seconds(1), isolation: #isolation,
                operation: { 0 }, matching: { $0 == 1 })
        }
        try await clock.waitForSleepers(1)
        waiting.cancel()
        await #expect(throws: CancellationError.self) { try await waiting.value }
        #expect(clock.sleeperCount == 0)
    }

    @Test func `a wait in a cancelled task throws without making an observation`() async {
        let reads = TestValueBox(0)
        let waiting = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            try await waitUntil(timeout: .seconds(60)) {
                reads.withValue { $0 += 1 }
                return true
            }
        }
        await #expect(throws: CancellationError.self) { try await waiting.value }
        #expect(reads.get() == 0)
    }

    @Test func `cancellation during the operation throws even when the condition holds`() async {
        let waiting = Task {
            try await waitUntil(timeout: .seconds(60)) {
                withUnsafeCurrentTask { $0?.cancel() }
                return true
            }
        }
        await #expect(throws: CancellationError.self) { try await waiting.value }
    }

    @Test func `the Boolean form returns when true and times out with false otherwise`() async throws {
        try await waitUntil(timeout: .zero) { true }
        let timeout = await #expect(throws: ObservationTimeout<Bool>.self) {
            try await waitUntil(timeout: .zero) { false }
        }
        #expect(timeout == ObservationTimeout(lastObservation: false))
    }
}
