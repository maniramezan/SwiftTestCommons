#if XCUI_AUTOMATION
    /// Decides when a value sampled over time has stopped changing.
    final class SettleTracker<Value: Equatable> {
        let quietPeriod: Duration
        private var last: Value?
        private var unchangedSince: ContinuousClock.Instant?

        init(quietPeriod: Duration) {
            self.quietPeriod = quietPeriod
        }

        /// Records a sample, nil when it could not be read, and returns whether the value has stayed
        /// the same for the quiet period. An unreadable sample starts over.
        func isSettled(_ value: Value?, at instant: ContinuousClock.Instant) -> Bool {
            guard let value else {
                last = nil
                unchangedSince = nil
                return false
            }
            guard value == last, let unchangedSince else {
                last = value
                unchangedSince = instant
                return quietPeriod <= .zero
            }
            return unchangedSince.duration(to: instant) >= quietPeriod
        }
    }
#endif
