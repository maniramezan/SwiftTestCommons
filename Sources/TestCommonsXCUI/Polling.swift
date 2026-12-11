#if os(macOS) || os(iOS) || os(visionOS) || os(tvOS)
    import Foundation

    /// Looks until `look` returns true or `timeout` passes, pausing `interval` between looks.
    ///
    /// A look that starts before the deadline decides the result even when it returns after it,
    /// so an accessibility query that stalls on a loaded simulator cannot turn a condition that
    /// already holds into a timeout. The first look is made before any pause.
    func poll(
        timeout: TimeInterval,
        interval: TimeInterval = 0.1,
        clock: () -> ContinuousClock.Instant = { ContinuousClock.now },
        pause: (TimeInterval) -> Void = { RunLoop.current.run(until: Date().addingTimeInterval($0)) },
        until look: () -> Bool
    ) -> Bool {
        let deadline = clock().advanced(by: .seconds(max(0, timeout)))
        while true {
            if look() {
                return true
            }
            guard clock() < deadline else {
                return false
            }
            pause(interval)
        }
    }
#endif
