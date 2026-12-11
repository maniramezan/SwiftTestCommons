#if os(macOS) || os(iOS) || os(visionOS) || os(tvOS)
    import Foundation

    /// Looks until `look` returns true or `timeout` passes, pausing up to `interval` between looks.
    ///
    /// A look that starts before the deadline decides the result even when it returns after it,
    /// so an accessibility query that stalls on a loaded simulator cannot turn a condition that
    /// already holds into a timeout. The first look is made before any pause, and the last pause
    /// ends at the deadline, where one more look is made.
    func poll(
        timeout: TimeInterval,
        interval: TimeInterval = 0.25,
        clock: () -> ContinuousClock.Instant = { ContinuousClock.now },
        pause: (TimeInterval) -> Void = { RunLoop.current.run(until: Date().addingTimeInterval($0)) },
        until look: () -> Bool
    ) -> Bool {
        let deadline = clock().advanced(by: .seconds(max(0, timeout)))
        while true {
            if look() {
                return true
            }
            let remaining = clock().duration(to: deadline)
            guard remaining > .zero else {
                return false
            }
            pause(min(interval, remaining.seconds))
        }
    }

    extension Duration {
        /// This duration in seconds.
        fileprivate var seconds: TimeInterval {
            let (seconds, attoseconds) = components
            return TimeInterval(seconds) + TimeInterval(attoseconds) / 1e18
        }
    }
#endif
