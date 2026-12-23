import Foundation
import Synchronization

/// A clock whose sleeps finish at once, moving its own time to each deadline.
///
/// Inject it wherever code accepts `some Clock<Duration>` and the test does not care about
/// the moments in between: a retry with backoff or a debounce runs to completion without
/// waiting, and ``now`` reports how much time the code believes has passed. Use
/// ``ManualClock`` instead when the test must observe state while a sleep is pending.
///
/// ```swift
/// let clock = ImmediateClock()
/// try await clock.sleep(for: .seconds(30))
/// // clock.now.offset is 30 seconds, and no real time has passed.
/// ```
///
/// Time never moves backward: a deadline earlier than ``now`` leaves it unchanged. When
/// several tasks sleep concurrently, time ends at the latest deadline. A cancelled task
/// throws `CancellationError` without moving time.
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Creating a clock
/// - ``init()``
/// - ``Instant``
///
/// ### Reading time
/// - ``now``
/// - ``minimumResolution``
/// - ``dateProvider(startingAt:)``
///
/// ### Sleeping
/// - ``sleep(until:tolerance:)``
public final class ImmediateClock: Clock, Sendable {
    /// A point in this clock's time, measured from the clock's creation.
    public typealias Instant = ManualClock.Instant

    private let current = Mutex(Instant(offset: .zero))

    /// Creates a clock whose current instant has a zero offset.
    public init() {}

    /// The latest deadline any sleep has reached, or a zero offset before the first sleep.
    public var now: Instant { current.withLock { $0 } }

    /// Zero: this clock has no scheduling granularity.
    public var minimumResolution: Duration { .zero }

    /// Returns a date provider that follows this clock's time.
    /// - Parameter start: The date reported while the clock's time is zero.
    /// - Returns: A closure that reports `start` moved forward by the time slept so far.
    public func dateProvider(startingAt start: Date) -> @Sendable () -> Date {
        { self.now.date(startingAt: start) }
    }

    /// Moves time to `deadline` and returns after yielding once to other tasks.
    ///
    /// The yield keeps a loop that only sleeps on this clock from starving its executor.
    /// - Parameters:
    ///   - deadline: The instant to move to; earlier instants leave time unchanged.
    ///   - tolerance: Ignored; this clock is exact.
    /// - Throws: `CancellationError` if the task is already cancelled.
    public func sleep(until deadline: Instant, tolerance: Duration? = nil) async throws(CancellationError) {
        if Task.isCancelled { throw CancellationError() }
        current.withLock { $0 = max($0, deadline) }
        await Task.yield()
    }
}
