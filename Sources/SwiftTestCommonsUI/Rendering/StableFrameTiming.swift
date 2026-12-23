#if HOSTING
    /// How long and how often a stable-render wait samples, and how many frames must agree.
    struct StableFrameTiming {
        let timeout: Duration
        let minFrames: Int
        let requiredStableFrames: Int
        let pollInterval: Duration

        init(timeout: Duration, minFrames: Int, requiredStableFrames: Int, pollInterval: Duration) {
            precondition(timeout >= .zero, "waitForStableRender needs a timeout of at least zero")
            precondition(pollInterval > .zero, "waitForStableRender needs a poll interval greater than zero")
            precondition(
                minFrames > 0 && requiredStableFrames > 0, "waitForStableRender needs positive frame counts")
            self.timeout = timeout
            self.minFrames = minFrames
            self.requiredStableFrames = requiredStableFrames
            self.pollInterval = pollInterval
        }
    }
#endif
