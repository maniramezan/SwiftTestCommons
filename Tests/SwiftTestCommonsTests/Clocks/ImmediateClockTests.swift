import Foundation
import Testing
import SwiftTestCommons

struct ImmediateClockTests {
    @Test func sleepsFinishAtOnceAndMoveTime() async throws {
        let clock = ImmediateClock()
        #expect(clock.now.offset == .zero)
        #expect(clock.minimumResolution == .zero)
        try await clock.sleep(for: .seconds(30))
        #expect(clock.now.offset == .seconds(30))
        try await clock.sleep(for: .seconds(1))
        #expect(clock.now.offset == .seconds(31))
    }

    @Test func timeNeverMovesBackward() async throws {
        let clock = ImmediateClock()
        try await clock.sleep(until: ImmediateClock.Instant(offset: .seconds(10)))
        try await clock.sleep(until: ImmediateClock.Instant(offset: .seconds(4)), tolerance: .seconds(1))
        #expect(clock.now.offset == .seconds(10))
    }

    @Test func aCancelledSleepThrowsWithoutMovingTime() async {
        let clock = ImmediateClock()
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            try await clock.sleep(for: .seconds(5))
        }
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(clock.now.offset == .zero)
    }

    @Test func aRetryLoopRunsToCompletion() async throws {
        let clock = ImmediateClock()
        var delay = Duration.seconds(1)
        for _ in 0..<5 {
            try await clock.sleep(for: delay)
            delay *= 2
        }
        #expect(clock.now.offset == .seconds(31))
    }

    @Test func dateProvidersFollowTheClock() async throws {
        let clock = ImmediateClock()
        let start = Date(timeIntervalSince1970: 1_000)
        let now = clock.dateProvider(startingAt: start)
        #expect(now() == start)
        try await clock.sleep(for: .milliseconds(2500))
        #expect(now() == start.addingTimeInterval(2.5))
    }
}
