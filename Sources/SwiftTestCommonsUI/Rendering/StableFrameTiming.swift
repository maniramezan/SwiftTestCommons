#if HOSTING
    /// How long and how often a stable-render wait samples, and how many frames must agree.
    struct StableFrameTiming {
        let timeout: Duration
        let minimumFrames: Int
        let requiredStableFrames: Int
        let pollInterval: Duration

        init(timeout: Duration, minimumFrames: Int, requiredStableFrames: Int, pollInterval: Duration) {
            precondition(timeout >= .zero && pollInterval > .zero)
            precondition(minimumFrames > 0 && requiredStableFrames > 0)
            self.timeout = timeout
            self.minimumFrames = minimumFrames
            self.requiredStableFrames = requiredStableFrames
            self.pollInterval = pollInterval
        }
    }
#endif
