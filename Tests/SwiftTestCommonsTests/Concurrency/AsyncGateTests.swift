import Foundation
import Testing
import SwiftTestCommons

struct AsyncGateTests {
    @Test func `opening releases the remaining waiters and lets later waits pass`() async throws {
        let gate = AsyncGate()
        #expect(!gate.isOpen)
        let first = Task { try await gate.wait() }
        let second = Task { try await gate.wait() }
        try await gate.waitForWaiters(2)
        first.cancel()
        await #expect(throws: CancellationError.self) { try await first.value }
        #expect(gate.waiterCount == 1)
        gate.open()
        gate.open()
        #expect(gate.isOpen)
        try await second.value
        try await gate.wait()
        #expect(gate.waiterCount == 0)
    }

    @Test func `opening resumes waiters in the order they arrived`() async throws {
        let gate = AsyncGate()
        let executor = SerialTaskExecutor()
        let resumed = CallRecorder<Int>()
        var waiters: [Task<Void, any Error>] = []
        for index in 0..<8 {
            waiters.append(
                Task(executorPreference: executor) {
                    try await gate.wait()
                    resumed.record(index)
                })
            try await gate.waitForWaiters(index + 1)
        }
        gate.open()
        for waiter in waiters { try await waiter.value }
        #expect(resumed.calls == Array(0..<8))
    }

    @Test func `a wait in a cancelled task throws and leaves no waiter behind`() async {
        let gate = AsyncGate()
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            try await gate.wait()
        }
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(gate.waiterCount == 0)
    }

    @Test func `a cancelled wait throws even when the gate is already open`() async {
        let gate = AsyncGate()
        gate.open()
        let task = Task {
            // The gate is open, so the wait would succeed; cancellation still wins.
            withUnsafeCurrentTask { $0?.cancel() }
            try await gate.wait()
        }
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    @Test func `waiting for waiters returns once enough have arrived`() async throws {
        let gate = AsyncGate()
        try await gate.waitForWaiters(0, timeout: .zero)
        let watching = Task { try await gate.waitForWaiters(3, timeout: .seconds(30)) }
        let waiters = (0..<3).map { _ in Task { try await gate.wait() } }
        try await watching.value
        #expect(gate.waiterCount == 3)
        gate.open()
        for waiter in waiters { try await waiter.value }
    }

    @Test func `waiting for missing waiters times out with the last count`() async throws {
        let gate = AsyncGate()
        let waiter = Task { try await gate.wait() }
        try await gate.waitForWaiters(1)
        let timeout = await #expect(throws: ObservationTimeout<Int>.self) {
            try await gate.waitForWaiters(2, timeout: .milliseconds(10))
        }
        #expect(timeout?.lastObservation == 1)
        gate.open()
        try await waiter.value
    }

    @Test func `a cancelled waiter no longer counts when waiting for waiters`() async throws {
        let gate = AsyncGate()
        let leaving = Task { try await gate.wait() }
        try await gate.waitForWaiters(1)
        leaving.cancel()
        await #expect(throws: CancellationError.self) { try await leaving.value }
        await #expect(throws: ObservationTimeout<Int>.self) {
            try await gate.waitForWaiters(1, timeout: .zero)
        }
    }
}
