#if HOSTING
    /// Counts consecutive identical frames and decides when to sample next.
    ///
    /// Two frame buffers alternate between samples, so a wait allocates twice however long it runs.
    struct StableFrameTracker {
        private let timing: StableFrameTiming
        private let deadline: ContinuousClock.Instant
        private var latest: RenderedFrame?
        private var scratch: RenderedFrame?
        private var sampled = 0
        private var stable = 0
        private var failure = RenderingError.unstable

        init(timing: StableFrameTiming, start: ContinuousClock.Instant) {
            self.timing = timing
            deadline = start.advanced(by: timing.timeout)
        }

        /// Takes one sample. A failed capture breaks the run of identical frames.
        /// - Returns: The frame, once enough consecutive samples were identical.
        /// - Throws: ``RenderingError/closed``, the one failure that later samples cannot recover from.
        mutating func sample(
            _ capture: (inout RenderedFrame?) throws(RenderingError) -> Void
        ) throws(RenderingError) -> RenderedFrame? {
            sampled += 1
            do {
                try capture(&scratch)
            } catch {
                guard error != .closed else { throw error }
                stable = 0
                failure = error
                return nil
            }
            stable = stable > 0 && scratch == latest ? stable + 1 : 1
            failure = .unstable
            swap(&scratch, &latest)
            return sampled >= timing.minimumFrames && stable >= timing.requiredStableFrames ? latest : nil
        }

        /// When to sample next: one interval from now, or at the deadline if that comes first.
        /// - Throws: Why the latest sample did not finish the wait, once the deadline has passed.
        func nextSample(after now: ContinuousClock.Instant) throws(RenderingError) -> ContinuousClock.Instant {
            guard now < deadline else { throw failure }
            return min(now.advanced(by: timing.pollInterval), deadline)
        }
    }
#endif
