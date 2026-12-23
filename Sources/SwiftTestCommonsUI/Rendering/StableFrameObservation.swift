#if HOSTING
    import Foundation

    /// Samples until enough consecutive frames match, pausing between samples.
    ///
    /// Samples once even with a zero timeout. The clock and pause are parameters so tests can
    /// drive the wait without real time passing.
    @MainActor
    func observeStableFrame(
        timing: StableFrameTiming, now: () -> ContinuousClock.Instant = { ContinuousClock.now },
        pause: @MainActor (ContinuousClock.Instant) -> Void = pumpMainRunLoop(until:),
        capture: (inout RenderedFrame?) throws(RenderingError) -> Void
    ) throws(RenderingError) -> RenderedFrame {
        var tracker = StableFrameTracker(timing: timing, start: now())
        while true {
            if let frame = try tracker.sample(capture) {
                return frame
            }
            pause(try tracker.nextSample(after: now()))
        }
    }

    /// The asynchronous form of ``observeStableFrame(timing:now:pause:capture:)``: it suspends
    /// between samples, which leaves the main actor free, and stops when the task is cancelled.
    @MainActor
    func observeStableFrame(
        timing: StableFrameTiming, now: () -> ContinuousClock.Instant = { ContinuousClock.now },
        pause: (ContinuousClock.Instant) async throws -> Void = { try await Task.sleep(until: $0, clock: .continuous) },
        capture: (inout RenderedFrame?) throws(RenderingError) -> Void
    ) async throws(RenderingError) -> RenderedFrame {
        var tracker = StableFrameTracker(timing: timing, start: now())
        while true {
            if let frame = try tracker.sample(capture) {
                return frame
            }
            let next = try tracker.nextSample(after: now())
            do {
                try await pause(next)
            } catch {
                throw .cancelled
            }
        }
    }

    /// Runs the main run loop until `instant`, however many input sources fire before then.
    @MainActor
    func pumpMainRunLoop(until instant: ContinuousClock.Instant) {
        let limit = Date(timeIntervalSinceNow: ContinuousClock.now.duration(to: instant) / .seconds(1))
        // A run loop mode without sources returns at once; the timer keeps it waiting instead.
        let timer = Timer(fire: limit, interval: 0, repeats: false) { _ in }
        RunLoop.main.add(timer, forMode: .default)
        defer { timer.invalidate() }
        // One call returns after the first input source it handles, not at the date.
        while ContinuousClock.now < instant {
            RunLoop.main.run(mode: .default, before: limit)
        }
    }
#endif
