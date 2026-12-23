/// Observes asynchronous state until it matches a predicate.
///
/// The deadline uses a monotonic clock. The operation must return promptly and
/// cooperate with cancellation; a deadline cannot interrupt arbitrary user code.
/// One observation is made even for a zero timeout. Errors propagate unchanged.
///
/// Observations back off: the first retry comes after one millisecond and each later delay
/// doubles until it reaches `pollInterval`, so a change that lands quickly is seen quickly
/// while a slow one is not polled more often than `pollInterval`.
///
/// The closures run in the caller's isolation, so they can read non-sendable state
/// such as a main-actor view model. Only the observed value must be sendable.
///
/// Available on every platform the package supports, including Linux.
/// - Parameters:
///   - timeout: The total observation budget, at least zero.
///   - pollInterval: The positive, longest delay between observations.
///   - isolation: The caller's actor; leave the default.
///   - operation: Reads the state without modifying it.
///   - predicate: Returns whether an observation satisfies the condition.
/// - Returns: The first matching observation.
/// - Throws: ``ObservationTimeout`` with the last value, cancellation, or an operation error.
/// - Precondition: `timeout` is not negative and `pollInterval` is greater than zero.
@discardableResult
public func waitUntil<Value: Sendable>(
    timeout: Duration,
    pollInterval: Duration = .milliseconds(10),
    isolation: isolated (any Actor)? = #isolation,
    operation: () async throws -> Value,
    matching predicate: (Value) -> Bool
) async throws -> Value {
    try await waitUntil(
        on: ContinuousClock(), timeout: timeout, pollInterval: pollInterval, isolation: isolation,
        operation: operation, matching: predicate)
}

/// Waits until a condition becomes true.
///
/// Shorthand for ``waitUntil(timeout:pollInterval:isolation:operation:matching:)`` when the
/// observed state is a single Boolean. The condition runs in the caller's isolation.
///
/// ```swift
/// try await waitUntil(timeout: .seconds(2)) { model.isLoaded }
/// ```
///
/// Available on every platform the package supports, including Linux.
/// - Parameters:
///   - timeout: The total observation budget, at least zero.
///   - pollInterval: The positive, longest delay between observations.
///   - isolation: The caller's actor; leave the default.
///   - condition: Reads the state without modifying it and returns whether it is satisfied.
/// - Throws: ``ObservationTimeout`` when the condition is still false at the deadline,
///   cancellation, or an error thrown by `condition`.
/// - Precondition: `timeout` is not negative and `pollInterval` is greater than zero.
public func waitUntil(
    timeout: Duration,
    pollInterval: Duration = .milliseconds(10),
    isolation: isolated (any Actor)? = #isolation,
    _ condition: () async throws -> Bool
) async throws {
    _ = try await waitUntil(
        on: ContinuousClock(), timeout: timeout, pollInterval: pollInterval, isolation: isolation,
        operation: condition, matching: { $0 })
}

/// The first delay between observations; later delays double up to the poll interval.
let initialPollDelay: Duration = .milliseconds(1)

/// Waits for a condition to become true on a supplied clock.
///
/// Follows ``waitUntil(timeout:pollInterval:isolation:_:)`` using the supplied clock.
/// When using ``ManualClock``, advance it from another task or the wait can remain suspended.
///
/// - Parameters:
///   - clock: The clock that measures the budget and schedules observations.
///   - timeout: The total observation budget, at least zero.
///   - pollInterval: The positive, longest delay between observations.
///   - isolation: The caller's actor; leave the default.
///   - condition: Reads the state without modifying it and returns whether it is satisfied.
/// - Throws: ``ObservationTimeout`` when the condition is still false at the deadline,
///   cancellation, or an error thrown by `condition`.
/// - Precondition: `timeout` is not negative and `pollInterval` is greater than zero.
public func waitUntil<Timer: Clock<Duration>>(
    on clock: Timer,
    timeout: Duration,
    pollInterval: Duration = .milliseconds(10),
    isolation: isolated (any Actor)? = #isolation,
    _ condition: () async throws -> Bool
) async throws {
    _ = try await waitUntil(
        on: clock, timeout: timeout, pollInterval: pollInterval, isolation: isolation,
        operation: condition, matching: { $0 })
}

/// Waits for a matching observation on a supplied clock.
///
/// Follows ``waitUntil(timeout:pollInterval:isolation:operation:matching:)`` using the supplied clock.
/// When using ``ManualClock``, advance it from another task or the wait can remain suspended.
///
/// - Parameters:
///   - clock: The clock that measures the budget and schedules observations.
///   - timeout: The total observation budget, at least zero.
///   - pollInterval: The positive, longest delay between observations.
///   - isolation: The caller's actor; leave the default.
///   - operation: Reads the state without modifying it.
///   - predicate: Returns whether an observation satisfies the condition.
/// - Returns: The first matching observation.
/// - Throws: ``ObservationTimeout`` with the last value, cancellation, or an operation error.
/// - Precondition: `timeout` is not negative and `pollInterval` is greater than zero.
@discardableResult
public func waitUntil<Value: Sendable, Timer: Clock<Duration>>(
    on clock: Timer,
    timeout: Duration,
    pollInterval: Duration = .milliseconds(10),
    isolation: isolated (any Actor)? = #isolation,
    operation: () async throws -> Value,
    matching predicate: (Value) -> Bool
) async throws -> Value {
    precondition(timeout >= .zero, "waitUntil needs a timeout of at least zero")
    precondition(pollInterval > .zero, "waitUntil needs a poll interval greater than zero")
    let deadline = clock.now.advanced(by: timeout)
    var delay = min(initialPollDelay, pollInterval)
    while true {
        try Task.checkCancellation()
        let value = try await operation()
        try Task.checkCancellation()
        if predicate(value) { return value }
        let now = clock.now
        let remaining = now.duration(to: deadline)
        guard remaining > .zero else {
            throw ObservationTimeout(lastObservation: value)
        }
        try await clock.sleep(until: now.advanced(by: min(delay, remaining)), tolerance: nil)
        delay = min(delay * 2, pollInterval)
    }
}
