import Foundation
import Testing

import SwiftTestCommons

struct ExpectStableTests {
    @Test func `the Boolean overload measures time on the supplied clock`() async throws {
        let clock = ImmediateClock()
        try await expectStable(on: clock, for: .milliseconds(7)) {
            clock.now.offset <= .milliseconds(7)
        }
        #expect(clock.now.offset == .milliseconds(7))
    }

    @Test func `state that keeps matching is observed until the duration ends`() async throws {
        let clock = ImmediateClock()
        let offsets = TestValueBox<[Duration]>([])
        let last = try await expectStable(
            on: clock, for: .milliseconds(25), pollInterval: .milliseconds(10), isolation: #isolation,
            operation: {
                offsets.withValue { observed in
                    observed.append(clock.now.offset)
                    return observed.count
                }
            }, matching: { _ in true })
        // The last delay is cut short so the final observation lands on the deadline.
        #expect(offsets.get() == [0, 10, 20, 25].map(Duration.milliseconds))
        #expect(last == 4)
    }

    @Test func `the first mismatch throws with its observation and the elapsed time`() async {
        let clock = ImmediateClock()
        let reads = TestValueBox(0)
        let violation = await #expect(throws: StabilityViolation<Int>.self) {
            try await expectStable(
                on: clock, for: .seconds(1), pollInterval: .milliseconds(10), isolation: #isolation,
                operation: {
                    reads.withValue { count in
                        count += 1
                        return count
                    }
                }, matching: { $0 < 3 })
        }
        #expect(violation == StabilityViolation(observation: 3, elapsed: .milliseconds(20)))
        #expect(reads.get() == 3)
    }

    @Test func `a zero duration makes exactly one observation`() async throws {
        #expect(try await expectStable(for: .zero, operation: { "idle" }, matching: { $0 == "idle" }) == "idle")
        try await expectStable(for: .zero) { true }
        await #expect(throws: StabilityViolation(observation: false, elapsed: .zero)) {
            try await expectStable(on: ImmediateClock(), for: .zero, pollInterval: .seconds(1), isolation: #isolation) {
                false
            } matching: {
                $0
            }
        }
    }

    @MainActor
    private final class Model {
        var saves = 0
    }

    @MainActor
    @Test func `closures can read main actor state from a main actor caller`() async throws {
        let model = Model()
        let saves = try await expectStable(for: .milliseconds(20), pollInterval: .milliseconds(5)) {
            model.saves
        } matching: {
            $0 == 0
        }
        #expect(saves == 0)
        try await expectStable(for: .milliseconds(5)) { model.saves == 0 }
        await #expect(throws: StabilityViolation<Bool>.self) {
            try await expectStable(for: .seconds(60)) { model.saves > 0 }
        }
    }

    @Test func `an error thrown by the condition propagates unchanged`() async {
        await #expect(throws: TestError("read")) {
            try await expectStable(for: .seconds(60)) { throw TestError("read") }
        }
    }

    @Test func `cancelling the task ends a check that is waiting to poll again`() async throws {
        let clock = ManualClock()
        let checking = Task {
            try await expectStable(
                on: clock, for: .seconds(60), pollInterval: .seconds(1), isolation: #isolation,
                operation: { 0 }, matching: { $0 == 0 })
        }
        try await clock.waitForSleepers(1)
        checking.cancel()
        await #expect(throws: CancellationError.self) { try await checking.value }
    }

    @Test func `cancellation during the operation throws even when the value matches`() async {
        let checking = Task {
            try await expectStable(for: .zero) {
                withUnsafeCurrentTask { $0?.cancel() }
                return true
            }
        }
        await #expect(throws: CancellationError.self) { try await checking.value }
    }
}
