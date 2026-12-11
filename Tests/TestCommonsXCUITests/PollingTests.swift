#if os(macOS) || os(iOS) || os(visionOS) || os(tvOS)
    import Foundation
    import Testing

    @testable import TestCommonsXCUI

    struct PollingTests {
        /// A clock the test advances by hand, read through `now`.
        private final class SteppedClock {
            private let start = ContinuousClock.now
            var elapsed: Duration = .zero
            var now: ContinuousClock.Instant { start.advanced(by: elapsed) }

            func advance(by seconds: TimeInterval) {
                elapsed += .milliseconds(Int((seconds * 1000).rounded()))
            }
        }

        @Test
        func aLookThatStartsBeforeTheDeadlineDecidesEvenWhenItEndsAfter() {
            let clock = SteppedClock()
            var looks = 0
            let met = poll(timeout: 5, clock: { clock.now }, pause: { clock.advance(by: $0) }) {
                looks += 1
                if looks == 2 {
                    // The second look stalls past the deadline, then finds the condition met.
                    clock.advance(by: 10)
                    return true
                }
                return false
            }
            #expect(met)
            #expect(looks == 2)
        }

        @Test
        func timesOutWhenNoLookSucceedsBeforeTheDeadline() {
            let clock = SteppedClock()
            var looks = 0
            let met = poll(timeout: 2, interval: 1, clock: { clock.now }, pause: { clock.advance(by: $0) }) {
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
        func theLastPauseEndsAtTheDeadline() {
            let clock = SteppedClock()
            var pauses: [TimeInterval] = []
            var looks = 0
            _ = poll(
                timeout: 1, interval: 0.4, clock: { clock.now },
                pause: { interval in
                    pauses.append(interval)
                    clock.advance(by: interval)
                }
            ) {
                looks += 1
                return false
            }
            #expect(pauses.count == 3)
            #expect(abs(pauses[0] - 0.4) < 0.001)
            #expect(abs(pauses[1] - 0.4) < 0.001)
            #expect(abs(pauses[2] - 0.2) < 0.001)
            #expect(looks == 4)
        }

        @Test
        func pausesDefaultToAQuarterSecond() {
            let clock = SteppedClock()
            var pauses: [TimeInterval] = []
            _ = poll(
                timeout: 0.5, clock: { clock.now },
                pause: { interval in
                    pauses.append(interval)
                    clock.advance(by: interval)
                }
            ) { false }
            #expect(pauses.count == 2)
            #expect(pauses.allSatisfy { abs($0 - 0.25) < 0.001 })
        }
    }
#endif
