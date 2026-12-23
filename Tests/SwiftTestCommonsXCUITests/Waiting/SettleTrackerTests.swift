#if XCUI_AUTOMATION
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct SettleTrackerTests {
        private let start = ContinuousClock.now

        private func at(_ milliseconds: Int) -> ContinuousClock.Instant {
            start.advanced(by: .milliseconds(milliseconds))
        }

        @Test func aValueSettlesAfterTheQuietPeriod() {
            let tracker = SettleTracker<Int>(quietPeriod: .milliseconds(300))
            #expect(!tracker.isSettled(1, at: at(0)))
            #expect(!tracker.isSettled(1, at: at(299)))
            #expect(tracker.isSettled(1, at: at(300)))
        }

        @Test func aChangeStartsTheQuietPeriodAgain() {
            let tracker = SettleTracker<Int>(quietPeriod: .milliseconds(300))
            #expect(!tracker.isSettled(1, at: at(0)))
            #expect(!tracker.isSettled(2, at: at(250)))
            #expect(!tracker.isSettled(2, at: at(400)))
            #expect(tracker.isSettled(2, at: at(550)))
        }

        @Test func anUnreadableSampleStartsOver() {
            let tracker = SettleTracker<Int>(quietPeriod: .milliseconds(300))
            #expect(!tracker.isSettled(1, at: at(0)))
            #expect(!tracker.isSettled(nil, at: at(200)))
            #expect(!tracker.isSettled(1, at: at(400)))
            #expect(tracker.isSettled(1, at: at(700)))
        }

        @Test func noQuietPeriodSettlesAtOnce() {
            let tracker = SettleTracker<Int>(quietPeriod: .zero)
            #expect(!tracker.isSettled(nil, at: at(0)))
            #expect(tracker.isSettled(1, at: at(0)))
        }
    }
#endif
