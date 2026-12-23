import Foundation
import Synchronization

/// A clock whose time advances only when a test calls ``advance(by:)`` or ``advance(to:)``.
///
/// Inject it wherever code accepts `some Clock<Duration>` to make debouncing, retries,
/// and timeouts deterministic. Advancing resumes every sleeper whose deadline has been
/// reached, in deadline order; sleepers with equal deadlines resume in the order they went to
/// sleep. The resumed tasks then run concurrently, so the order in which they execute is not
/// guaranteed unless they share a serial executor. Cancelling a sleeping task removes only that
/// sleeper and throws `CancellationError`; no task is created to deliver cancellation.
///
/// Start the code under test, wait for it to suspend with ``waitForSleepers(_:timeout:)``,
/// then advance. Advancing before a sleep registers does not wake it later.
///
/// Each advance moves time directly to its target. A task that wakes and sleeps again
/// measures its next deadline from the new ``now``, so one large advance does not run
/// several iterations of a sleep loop. To drive a loop that sleeps one second three
/// times, call ``advance(by:steps:waitingForSleepers:timeout:)`` with three steps, or
/// call ``advanceToNextSleeper()`` once per iteration when the delays are not known.
///
/// Use ``ImmediateClock`` instead when the test only needs sleeps to finish at once.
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
/// - ``sleeperCount``
/// - ``nextDeadline``
/// - ``waitForSleepers(_:timeout:)``
///
/// ### Advancing time
/// - ``advance(by:)``
/// - ``advance(to:)``
/// - ``advanceToNextSleeper()``
/// - ``advance(by:steps:waitingForSleepers:timeout:)``
public final class ManualClock: Clock, Sendable {
    /// A point in manual time, measured from the clock's creation.
    ///
    /// ``ImmediateClock`` measures time with the same instants.
    ///
    /// ## Topics
    ///
    /// ### Creating an instant
    /// - ``init(offset:)``
    ///
    /// ### Measuring manual time
    /// - ``offset``
    /// - ``advanced(by:)``
    /// - ``duration(to:)``
    /// - ``<(_:_:)``
    ///
    /// ### Bridging to dates
    /// - ``date(startingAt:)``
    public struct Instant: InstantProtocol, Sendable, Hashable {
        /// The elapsed manual time since the clock started at zero.
        public let offset: Duration

        /// Creates the instant a given amount of manual time after a clock's creation.
        ///
        /// Pass the result to ``ManualClock/advance(to:)`` or ``ManualClock/sleep(until:tolerance:)``.
        /// - Parameter offset: The elapsed manual time since the clock started at zero.
        public init(offset: Duration) {
            self.offset = offset
        }

        /// Returns the instant a duration after this one.
        /// - Parameter duration: The amount of manual time to add; may be negative.
        /// - Returns: The resulting instant.
        public func advanced(by duration: Duration) -> Instant {
            Instant(offset: offset + duration)
        }

        /// Returns the duration from this instant to another.
        /// - Parameter other: The later or earlier instant.
        /// - Returns: A positive duration when `other` is later.
        public func duration(to other: Instant) -> Duration {
            other.offset - offset
        }

        /// Orders instants by their offsets.
        /// - Parameters:
        ///   - lhs: The first instant.
        ///   - rhs: The second instant.
        /// - Returns: Whether `lhs` occurs before `rhs`.
        public static func < (lhs: Instant, rhs: Instant) -> Bool {
            lhs.offset < rhs.offset
        }

        /// Returns the wall-clock date this instant stands for.
        /// - Parameter start: The date at which the clock's time was zero.
        /// - Returns: `start` moved forward by ``offset``.
        public func date(startingAt start: Date) -> Date {
            start.addingTimeInterval(offset.timeInterval)
        }
    }

    private struct State {
        var now = Instant(offset: .zero)
        /// Sleeping tasks, tagged with the deadline each one waits for.
        var sleepers = WaiterRegistry<Instant>()
    }

    private let state = Mutex(State())
    private let changes = ChangeSignal()

    /// Creates a clock whose current instant has a zero offset.
    public init() {}

    /// The current manual instant.
    public var now: Instant { state.withLock { $0.now } }

    /// Zero: manual time has no scheduling granularity.
    public var minimumResolution: Duration { .zero }

    /// The number of tasks currently suspended in ``sleep(until:tolerance:)``.
    public var sleeperCount: Int { state.withLock { $0.sleepers.count } }

    /// The earliest deadline any sleeping task waits for, or `nil` when no task is sleeping.
    public var nextDeadline: Instant? { state.withLock { $0.sleepers.tags.min() } }

    /// Returns a date provider that follows manual time.
    ///
    /// Inject the result where code asks for the current date through a closure, so date
    /// arithmetic and sleeps stay on one timeline:
    ///
    /// ```swift
    /// let clock = ManualClock()
    /// let now = clock.dateProvider(startingAt: Date(timeIntervalSince1970: 0))
    /// clock.advance(by: .seconds(90))
    /// // now() is 90 seconds after the start date.
    /// ```
    /// - Parameter start: The date reported while the clock's time is zero.
    /// - Returns: A closure that reports `start` moved forward by the manual time elapsed so far.
    public func dateProvider(startingAt start: Date) -> @Sendable () -> Date {
        { self.now.date(startingAt: start) }
    }

    /// Suspends until manual time reaches `deadline`.
    ///
    /// Deadlines at or before ``now`` return immediately. The tolerance is ignored.
    /// - Parameters:
    ///   - deadline: The instant at which to resume.
    ///   - tolerance: Ignored; manual time is exact.
    /// - Throws: `CancellationError` if the task is cancelled before or while sleeping.
    public func sleep(until deadline: Instant, tolerance: Duration? = nil) async throws(CancellationError) {
        try await WaiterRegistry<Instant>.suspend { id, continuation in
            let admission = state.withLock { state in
                let isDue = deadline <= state.now
                return state.sleepers.admit(id, tag: deadline, continuation: continuation, isSatisfied: isDue)
            }
            if admission == .suspended {
                changes.notify()
            }
            return admission
        } remove: { id in
            let sleeper = self.state.withLock { $0.sleepers.remove(id) }
            if sleeper != nil {
                self.changes.notify()
            }
            return sleeper
        }
    }

    /// Advances manual time and resumes every sleeper whose deadline has been reached.
    ///
    /// Time moves directly to the target; sleeps registered by resumed tasks start from it.
    /// - Parameter duration: A nonnegative amount of manual time.
    /// - Precondition: `duration` is not negative; manual time cannot move backward.
    public func advance(by duration: Duration) {
        precondition(duration >= .zero, "ManualClock cannot move backward")
        move { $0.now.advanced(by: duration) }
    }

    /// Moves manual time to `instant` and resumes sleepers due at or before it.
    ///
    /// An instant earlier than ``now`` leaves time unchanged. Build a target with
    /// ``Instant/init(offset:)`` or from ``now`` with ``Instant/advanced(by:)``.
    /// - Parameter instant: The target instant.
    public func advance(to instant: Instant) {
        move { _ in instant }
    }

    /// Moves manual time to the earliest sleeper's deadline and resumes the sleepers due then.
    ///
    /// Use this to step through code whose delays the test does not know, such as a retry
    /// with exponential backoff: wait for the sleeper, advance to it, and read how long it slept.
    ///
    /// ```swift
    /// try await clock.waitForSleepers(1)
    /// let slept = clock.advanceToNextSleeper()
    /// ```
    /// - Returns: The amount of manual time that passed, or `nil` when no task is sleeping.
    @discardableResult
    public func advanceToNextSleeper() -> Duration? {
        move { $0.sleepers.tags.min() }
    }

    /// Moves time forward to the target `destination` picks, then resumes the sleepers due there.
    /// - Returns: The manual time that passed, or `nil` when `destination` picked no target.
    @discardableResult
    private func move(_ destination: (State) -> Instant?) -> Duration? {
        let (elapsed, due): (Duration?, [WaiterRegistry<Instant>.Waiter]) = state.withLock { state in
            guard let target = destination(state) else {
                return (nil, [])
            }
            let start = state.now
            let now = max(start, target)
            state.now = now
            // Sorting is stable, so sleepers with equal deadlines stay in registration order.
            return (start.duration(to: now), state.sleepers.removeAll { $0 <= now }.sorted { $0.tag < $1.tag })
        }
        if !due.isEmpty {
            changes.notify()
        }
        for sleeper in due { sleeper.resume() }
        return elapsed
    }

    /// Waits in real time until at least `count` tasks are sleeping on this clock.
    ///
    /// Wakes when a sleep registers rather than polling.
    /// - Parameters:
    ///   - count: The nonnegative number of sleepers to wait for.
    ///   - timeout: The real-time observation budget.
    /// - Throws: ``ObservationTimeout`` with the last sleeper count, or cancellation.
    /// - Precondition: `count` and `timeout` are not negative.
    public func waitForSleepers(_ count: Int, timeout: Duration = .seconds(2)) async throws {
        precondition(count >= 0, "A sleeper count cannot be negative")
        _ = try await changes.observe(
            timeout: timeout, operation: { self.sleeperCount }, matching: { $0 >= count })
    }

    /// Drives a sleep loop through several iterations, one step at a time.
    ///
    /// Before each step, waits for `sleepers` tasks to be sleeping, then advances by `step`.
    /// This replaces a hand-written wait-and-advance loop; one large advance would run only
    /// one iteration because each new sleep is measured from the advanced time.
    /// - Parameters:
    ///   - step: The nonnegative amount of manual time to advance per iteration.
    ///   - steps: The nonnegative number of advances.
    ///   - sleepers: The nonnegative number of sleepers to wait for before each advance.
    ///   - timeout: The real-time budget for each sleeper wait.
    /// - Throws: ``ObservationTimeout`` when a loop stops sleeping, or cancellation.
    /// - Precondition: `step`, `steps`, `sleepers`, and `timeout` are not negative.
    public func advance(
        by step: Duration, steps: Int, waitingForSleepers sleepers: Int = 1, timeout: Duration = .seconds(2)
    ) async throws {
        precondition(steps >= 0, "A step count cannot be negative")
        for _ in 0..<steps {
            try await waitForSleepers(sleepers, timeout: timeout)
            advance(by: step)
        }
    }
}
