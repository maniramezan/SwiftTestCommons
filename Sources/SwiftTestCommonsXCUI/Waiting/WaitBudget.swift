#if XCUI_AUTOMATION
    /// One timeout shared by every phase of a helper.
    ///
    /// A helper that waits more than once, such as for a field to be hittable and then for its new
    /// value, gives each phase what is left of one budget, so the caller's timeout bounds the whole
    /// call rather than each step.
    struct WaitBudget {
        private let timeout: Duration
        private let start: ContinuousClock.Instant
        private let clock: () -> ContinuousClock.Instant

        init(_ timeout: Duration, clock: @escaping () -> ContinuousClock.Instant = { ContinuousClock.now }) {
            self.timeout = timeout
            self.clock = clock
            start = clock()
        }

        /// The part of the timeout not yet spent, never negative.
        var remaining: Duration { max(.zero, timeout - start.duration(to: clock())) }
    }
#endif
