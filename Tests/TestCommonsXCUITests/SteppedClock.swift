#if XCUI_AUTOMATION
    /// A clock the test advances by hand, read through `now`.
    final class SteppedClock {
        private let start = ContinuousClock.now
        private(set) var elapsed: Duration = .zero
        var now: ContinuousClock.Instant { start.advanced(by: elapsed) }

        func advance(by duration: Duration) {
            elapsed += duration
        }
    }
#endif
