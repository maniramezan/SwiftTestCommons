#if XCUI_AUTOMATION
    import Foundation
    import SwiftTestCommons

    /// Looks until `look` returns true or `timeout` passes, pausing between looks.
    ///
    /// The first look is made before any pause. Pauses start at `initialInterval` and double up to
    /// `maxInterval`, and the last pause ends at the deadline, where one more look is made.
    /// A look that starts before the deadline decides the result even when it returns after it,
    /// so an accessibility query that stalls on a loaded simulator cannot turn a condition that
    /// already holds into a timeout.
    func poll(
        timeout: Duration,
        initialInterval: Duration = WaitTuning.pollInitialInterval,
        maxInterval: Duration = WaitTuning.pollMaxInterval,
        clock: () -> ContinuousClock.Instant = { ContinuousClock.now },
        pause: (Duration) -> Void = { RunLoop.current.run(until: Date().addingTimeInterval($0.timeInterval)) },
        until look: () -> Bool
    ) -> Bool {
        let start = clock()
        var interval = initialInterval
        while true {
            if look() {
                return true
            }
            let remaining = timeout - start.duration(to: clock())
            guard remaining > .zero else {
                return false
            }
            pause(min(interval, remaining))
            interval = min(interval * 2, maxInterval)
        }
    }
#endif
