#if os(macOS) || os(iOS) || os(visionOS) || os(tvOS)
    import Foundation
    import Testing

    @testable import TestCommonsXCUI

    struct PollingTests {
        /// A clock the test advances by hand, read through `now`.
        private final class ManualClock {
            private let start = ContinuousClock.now
            var elapsed: Duration = .zero
            var now: ContinuousClock.Instant { start.advanced(by: elapsed) }
        }

        @Test
        func aLookThatStartsBeforeTheDeadlineDecidesEvenWhenItEndsAfter() {
            let clock = ManualClock()
            var looks = 0
            let met = poll(timeout: 5, clock: { clock.now }, pause: { _ in clock.elapsed += .seconds(1) }) {
                looks += 1
                if looks == 2 {
                    // The second look stalls past the deadline, then finds the condition met.
                    clock.elapsed += .seconds(10)
                    return true
                }
                return false
            }
            #expect(met)
            #expect(looks == 2)
        }

        @Test
        func timesOutWhenNoLookSucceedsBeforeTheDeadline() {
            let clock = ManualClock()
            var looks = 0
            let met = poll(timeout: 2, clock: { clock.now }, pause: { _ in clock.elapsed += .seconds(1) }) {
                looks += 1
                return false
            }
            #expect(!met)
            #expect(looks == 3)
        }

        @Test
        func succeedsOnTheFirstLookWithoutPausing() {
            var pauses = 0
            let met = poll(timeout: 1, pause: { _ in pauses += 1 }) { true }
            #expect(met)
            #expect(pauses == 0)
        }

        @Test
        func zeroOrNegativeTimeoutLooksOnce() {
            for timeout in [0.0, -1.0] {
                var looks = 0
                let met = poll(timeout: timeout, pause: { _ in Issue.record("Paused with no time left") }) {
                    looks += 1
                    return false
                }
                #expect(!met)
                #expect(looks == 1)
            }
        }

        @Test
        func pausesForTheRequestedInterval() {
            let clock = ManualClock()
            var intervals: [TimeInterval] = []
            _ = poll(
                timeout: 1, interval: 0.25, clock: { clock.now },
                pause: { interval in
                    intervals.append(interval)
                    clock.elapsed += .milliseconds(250)
                }
            ) { false }
            #expect(intervals == [0.25, 0.25, 0.25, 0.25])
        }
    }
#endif
