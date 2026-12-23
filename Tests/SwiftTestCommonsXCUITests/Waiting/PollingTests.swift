#if XCUI_AUTOMATION
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct PollingTests {
        /// Runs a poll that never succeeds and returns its pauses and the number of looks.
        private func unmetPoll(
            timeout: Duration, initial: Duration = WaitTuning.pollInitialInterval,
            maximum: Duration = WaitTuning.pollMaximumInterval
        ) -> (pauses: [Duration], looks: Int) {
            let clock = SteppedClock()
            var pauses: [Duration] = []
            var looks = 0
            let met = poll(
                timeout: timeout, initialInterval: initial, maximumInterval: maximum, clock: { clock.now },
                pause: {
                    pauses.append($0)
                    clock.advance(by: $0)
                }
            ) {
                looks += 1
                return false
            }
            #expect(!met)
            return (pauses, looks)
        }

        @Test func pausesDoubleUpToTheMaximumAndEndAtTheDeadline() {
            let result = unmetPoll(timeout: .seconds(1))
            #expect(result.pauses == [50, 100, 200, 250, 250, 150].map { .milliseconds($0) })
            #expect(result.looks == 7)
        }

        @Test func intervalsCanBeSet() {
            let result = unmetPoll(timeout: .seconds(2), initial: .seconds(1), maximum: .seconds(1))
            #expect(result.pauses == [.seconds(1), .seconds(1)])
        }

        @Test(arguments: [Duration.zero, .seconds(-1)])
        func aZeroOrNegativeTimeoutLooksOnce(timeout: Duration) {
            let result = unmetPoll(timeout: timeout)
            #expect(result.pauses.isEmpty)
            #expect(result.looks == 1)
        }

        @Test func aChangeSoonAfterTheStartIsSeenSoon() {
            let clock = SteppedClock()
            let met = poll(timeout: .seconds(5), clock: { clock.now }, pause: { clock.advance(by: $0) }) {
                clock.elapsed >= .milliseconds(50)
            }
            #expect(met)
            #expect(clock.elapsed == .milliseconds(50))
        }

        @Test func aLookThatStartsBeforeTheDeadlineDecidesEvenWhenItEndsAfter() {
            let clock = SteppedClock()
            var looks = 0
            let met = poll(timeout: .seconds(5), clock: { clock.now }, pause: { clock.advance(by: $0) }) {
                looks += 1
                guard looks == 2 else { return false }
                // The second look stalls past the deadline, then finds the condition met.
                clock.advance(by: .seconds(10))
                return true
            }
            #expect(met)
            #expect(looks == 2)
        }

        @Test func succeedsOnTheFirstLookWithoutPausing() {
            #expect(poll(timeout: .seconds(1), pause: { _ in Issue.record("Paused after a met look") }) { true })
        }

        @Test func theDefaultPauseLetsTimePass() {
            let start = ContinuousClock.now
            #expect(!poll(timeout: .milliseconds(20)) { false })
            #expect(start.duration(to: .now) >= .milliseconds(20))
        }
    }
#endif
