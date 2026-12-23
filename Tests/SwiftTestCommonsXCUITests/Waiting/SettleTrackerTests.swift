#if XCUI_AUTOMATION
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct SettleTrackerTests {
        private let start = ContinuousClock.now

        private func at(_ milliseconds: Int) -> ContinuousClock.Instant {
            start.advanced(by: .milliseconds(milliseconds))
        }

        @Test func `a value settles after the quiet period`() {
            let tracker = SettleTracker<Int>(quietPeriod: .milliseconds(300))
            #expect(!tracker.isSettled(1, at: at(0)))
            #expect(!tracker.isSettled(1, at: at(299)))
            #expect(tracker.isSettled(1, at: at(300)))
        }

        @Test func `a change starts the quiet period again`() {
            let tracker = SettleTracker<Int>(quietPeriod: .milliseconds(300))
            #expect(!tracker.isSettled(1, at: at(0)))
            #expect(!tracker.isSettled(2, at: at(250)))
            #expect(!tracker.isSettled(2, at: at(400)))
            #expect(tracker.isSettled(2, at: at(550)))
        }

        @Test func `an unreadable sample starts over`() {
            let tracker = SettleTracker<Int>(quietPeriod: .milliseconds(300))
            #expect(!tracker.isSettled(1, at: at(0)))
            #expect(!tracker.isSettled(nil, at: at(200)))
            #expect(!tracker.isSettled(1, at: at(400)))
            #expect(tracker.isSettled(1, at: at(700)))
        }

        @Test func `a value settles at once without a quiet period`() {
            let tracker = SettleTracker<Int>(quietPeriod: .zero)
            #expect(!tracker.isSettled(nil, at: at(0)))
            #expect(tracker.isSettled(1, at: at(0)))
        }
    }
#endif
