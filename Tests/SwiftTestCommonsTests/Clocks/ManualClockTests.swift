import Dispatch
import Foundation
import Testing
import SwiftTestCommons

struct ManualClockTests {
    @Test func `sleeping until now or for zero time returns immediately`() async throws {
        let clock = ManualClock()
        try await clock.sleep(until: clock.now)
        try await clock.sleep(for: .zero)
        #expect(clock.now.offset == .zero)
        #expect(clock.minimumResolution == .zero)
    }

    @Test func `advancing resumes only the sleepers whose deadline has passed`() async throws {
        let clock = ManualClock()
        let order = TestValueBox<[Int]>([])
        let short = Task {
            try await clock.sleep(for: .seconds(1))
            order.withValue { $0.append(1) }
        }
        let long = Task {
            try await clock.sleep(for: .seconds(5))
            order.withValue { $0.append(5) }
        }
        try await clock.waitForSleepers(2)
        clock.advance(by: .seconds(2))
        try await short.value
        #expect(order.get() == [1])
        #expect(clock.sleeperCount == 1)
        clock.advance(to: clock.now.advanced(by: .seconds(3)))
        try await long.value
        #expect(order.get() == [1, 5])
        #expect(clock.now.offset == .seconds(5))
    }

    @Test func `concurrent relative advances add up without losing any`() async throws {
        let clock = ManualClock()
        async let sleeper: Void = clock.sleep(until: clock.now.advanced(by: .seconds(10_000)))
        try await clock.waitForSleepers(1)

        DispatchQueue.concurrentPerform(iterations: 10_000) { _ in
            clock.advance(by: .seconds(1))
        }

        #expect(clock.now.offset == .seconds(10_000))
        #expect(clock.sleeperCount == 0)
        // Resume any remaining sleeper if a regression leaves the clock short of its deadline.
        clock.advance(by: .seconds(10_000))
        try await sleeper
    }

    @Test func `a child task's sleep is cancelled when its parent scope throws`() async throws {
        let clock = ManualClock()
        func observe() async throws {
            async let _: Void = clock.sleep(for: .seconds(30))
            try await clock.waitForSleepers(1)
            throw TestError()
        }

        await #expect(throws: TestError()) { try await observe() }
        #expect(clock.sleeperCount == 0)
    }

    @Test func `advancing to an earlier instant leaves the time unchanged`() {
        let clock = ManualClock()
        clock.advance(by: .seconds(3))
        clock.advance(to: ManualClock.Instant(offset: .seconds(1)))
        #expect(clock.now.offset == .seconds(3))
    }

    @Test func `cancelling one sleeper leaves the others waiting`() async throws {
        let clock = ManualClock()
        let cancelled = Task { try await clock.sleep(for: .seconds(1)) }
        let kept = Task { try await clock.sleep(for: .seconds(1)) }
        try await clock.waitForSleepers(2)
        cancelled.cancel()
        await #expect(throws: CancellationError.self) { try await cancelled.value }
        #expect(clock.sleeperCount == 1)
        clock.advance(by: .seconds(1))
        try await kept.value
    }

    @Test(arguments: [Duration.zero, .seconds(1)])
    func `a sleep in a cancelled task throws without registering a sleeper`(duration: Duration) async {
        let clock = ManualClock()
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            try await clock.sleep(for: duration)
        }
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(clock.sleeperCount == 0)
    }

    @Test func `waiting for sleepers that never arrive times out`() async {
        await #expect(throws: ObservationTimeout<Int>.self) {
            try await ManualClock().waitForSleepers(1, timeout: .milliseconds(10))
        }
    }

    @Test func `one long advance runs only one iteration of a sleep loop`() async throws {
        let clock = ManualClock()
        let ticks = TestValueBox(0)
        let poller = Task {
            for _ in 0..<3 {
                try await clock.sleep(for: .seconds(1))
                ticks.withValue { $0 += 1 }
            }
        }
        try await clock.waitForSleepers(1)
        clock.advance(by: .seconds(5))
        // The loop's next sleep is measured from the new time, so it waits for a later advance.
        try await clock.waitForSleepers(1)
        #expect(ticks.get() == 1)
        #expect(clock.now.offset == .seconds(5))

        for _ in 0..<2 {
            try await clock.waitForSleepers(1)
            clock.advance(by: .seconds(1))
        }
        try await poller.value
        #expect(ticks.get() == 3)
    }

    @Test func `the next deadline is that of the earliest sleeper, or nil when nobody sleeps`() async throws {
        let clock = ManualClock()
        #expect(clock.nextDeadline == nil)
        #expect(clock.advanceToNextSleeper() == nil)
        #expect(clock.now.offset == .zero)
        let short = Task { try await clock.sleep(for: .seconds(2)) }
        let long = Task { try await clock.sleep(for: .seconds(7)) }
        try await clock.waitForSleepers(2)
        #expect(clock.nextDeadline == ManualClock.Instant(offset: .seconds(2)))
        #expect(clock.advanceToNextSleeper() == .seconds(2))
        try await short.value
        #expect(clock.sleeperCount == 1)
        #expect(clock.nextDeadline?.offset == .seconds(7))
        #expect(clock.advanceToNextSleeper() == .seconds(5))
        try await long.value
        #expect(clock.now.offset == .seconds(7))
        #expect(clock.nextDeadline == nil)
    }

    @Test func `advancing to the next sleeper reports each delay of a backoff loop`() async throws {
        let clock = ManualClock()
        let retrying = Task {
            var delay = Duration.seconds(1)
            for _ in 0..<4 {
                try await clock.sleep(for: delay)
                delay *= 2
            }
        }
        var slept: [Duration] = []
        for _ in 0..<4 {
            try await clock.waitForSleepers(1)
            slept.append(try #require(clock.advanceToNextSleeper()))
        }
        try await retrying.value
        #expect(slept == [1, 2, 4, 8].map(Duration.seconds))
        #expect(clock.now.offset == .seconds(15))
    }

    @Test func `sleepers with the same deadline all resume in one advance`() async throws {
        let clock = ManualClock()
        let sleepers = (0..<3).map { _ in Task { try await clock.sleep(for: .seconds(1)) } }
        try await clock.waitForSleepers(3)
        #expect(clock.advanceToNextSleeper() == .seconds(1))
        for sleeper in sleepers { try await sleeper.value }
        #expect(clock.sleeperCount == 0)
    }

    @Test func `sleepers resume by deadline, then in the order they registered`() async throws {
        let clock = ManualClock()
        let executor = SerialTaskExecutor()
        let resumed = CallRecorder<Int>()
        var sleepers: [Task<Void, any Error>] = []
        for (index, seconds) in [3, 1, 2, 1, 3, 1, 2, 1].enumerated() {
            sleepers.append(
                Task(executorPreference: executor) {
                    try await clock.sleep(for: .seconds(seconds))
                    resumed.record(index)
                })
            try await clock.waitForSleepers(index + 1)
        }
        clock.advance(by: .seconds(3))
        for sleeper in sleepers { try await sleeper.value }
        #expect(resumed.calls == [1, 3, 5, 7, 2, 6, 0, 4])
    }

    @Test func `a date provider follows manual advances from its starting date`() {
        let clock = ManualClock()
        let start = Date(timeIntervalSince1970: 86_400)
        let now = clock.dateProvider(startingAt: start)
        #expect(now() == start)
        clock.advance(by: .seconds(90))
        #expect(now() == start.addingTimeInterval(90))
        clock.advance(to: ManualClock.Instant(offset: .milliseconds(90_500)))
        #expect(now() == start.addingTimeInterval(90.5))
        #expect(ManualClock.Instant(offset: .seconds(-30)).date(startingAt: start) == start.addingTimeInterval(-30))
    }

    @Test func `instants order by offset and measure the signed duration between them`() {
        let start = ManualClock.Instant(offset: .seconds(1))
        let later = start.advanced(by: .milliseconds(500))
        #expect(start < later)
        #expect(start.duration(to: later) == .milliseconds(500))
        #expect(later.duration(to: start) == .milliseconds(-500))
    }

    @Test func `a stepped advance runs every loop iteration and times out when no sleeper is left`() async throws {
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
        #expect(clock.now.offset == .seconds(3))
        await #expect(throws: ObservationTimeout<Int>.self) {
            try await clock.advance(by: .seconds(1), steps: 1, timeout: .milliseconds(10))
        }
        #expect(clock.now.offset == .seconds(3))
    }
}
