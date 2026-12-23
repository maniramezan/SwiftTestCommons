/// Checks that asynchronous state keeps matching a predicate for a whole duration.
///
/// Use it for "nothing happens" assertions that ``waitUntil(timeout:pollInterval:isolation:operation:matching:)``
/// cannot express, such as a debounced save that must not fire early or a banner that must
/// stay visible. The state is observed immediately, then every `pollInterval`, and once more
/// when the duration ends. The first observation that fails the predicate throws at once.
///
/// The closures run in the caller's isolation, so they can read non-sendable state such as a
/// main-actor view model. The check lasts `duration` in real time even when it passes, so keep
/// the duration as short as the behavior under test allows.
///
/// Available on every platform the package supports, including Linux.
/// - Parameters:
///   - duration: How long the state must keep matching, at least zero.
///   - pollInterval: The positive delay between observations.
///   - isolation: The caller's actor; leave the default.
///   - operation: Reads the state without modifying it.
///   - predicate: Returns whether an observation is still acceptable.
/// - Returns: The last observation, made when the duration ended.
/// - Throws: ``StabilityViolation`` with the first observation that did not match,
///   cancellation, or an operation error.
/// - Precondition: `duration` is not negative and `pollInterval` is greater than zero.
@discardableResult
public func expectStable<Value: Sendable>(
    for duration: Duration,
    pollInterval: Duration = .milliseconds(10),
    isolation: isolated (any Actor)? = #isolation,
    operation: () async throws -> Value,
    matching predicate: (Value) -> Bool
) async throws -> Value {
    try await expectStable(
        on: ContinuousClock(), for: duration, pollInterval: pollInterval, isolation: isolation,
        operation: operation, matching: predicate)
}

/// Checks that a condition stays true for a whole duration.
///
/// Shorthand for ``expectStable(for:pollInterval:isolation:operation:matching:)`` when the
/// observed state is a single Boolean. The condition runs in the caller's isolation.
///
/// ```swift
/// try await expectStable(for: .milliseconds(200)) { recorder.callCount == 0 }
/// ```
///
/// Available on every platform the package supports, including Linux.
/// - Parameters:
///   - duration: How long the condition must stay true, at least zero.
///   - pollInterval: The positive delay between observations.
///   - isolation: The caller's actor; leave the default.
///   - condition: Reads the state without modifying it and returns whether it still holds.
/// - Throws: ``StabilityViolation`` when the condition becomes false, cancellation, or an
///   error thrown by `condition`.
/// - Precondition: `duration` is not negative and `pollInterval` is greater than zero.
public func expectStable(
    for duration: Duration,
    pollInterval: Duration = .milliseconds(10),
    isolation: isolated (any Actor)? = #isolation,
    _ condition: () async throws -> Bool
) async throws {
    _ = try await expectStable(
        on: ContinuousClock(), for: duration, pollInterval: pollInterval, isolation: isolation,
        operation: condition, matching: { $0 })
}

/// Checks that a condition stays true on a supplied clock.
///
/// Follows ``expectStable(for:pollInterval:isolation:_:)`` using the supplied clock.
/// When using ``ManualClock``, advance it from another task or the wait can remain suspended.
///
/// - Parameters:
///   - clock: The clock that measures the budget and schedules observations.
///   - duration: How long the condition must stay true, at least zero.
///   - pollInterval: The positive delay between observations.
///   - isolation: The caller's actor; leave the default.
///   - condition: Reads the state without modifying it and returns whether it still holds.
/// - Throws: ``StabilityViolation`` when the condition becomes false, cancellation, or an
///   error thrown by `condition`.
/// - Precondition: `duration` is not negative and `pollInterval` is greater than zero.
public func expectStable<Timer: Clock<Duration>>(
    on clock: Timer,
    for duration: Duration,
    pollInterval: Duration = .milliseconds(10),
    isolation: isolated (any Actor)? = #isolation,
    _ condition: () async throws -> Bool
) async throws {
    _ = try await expectStable(
        on: clock, for: duration, pollInterval: pollInterval, isolation: isolation,
        operation: condition, matching: { $0 })
}

/// Checks that observations keep matching a predicate on a supplied clock.
///
/// Follows ``expectStable(for:pollInterval:isolation:operation:matching:)`` using the supplied clock.
/// When using ``ManualClock``, advance it from another task or the wait can remain suspended.
///
/// - Parameters:
///   - clock: The clock that measures the budget and schedules observations.
///   - duration: How long the state must keep matching, at least zero.
///   - pollInterval: The positive delay between observations.
///   - isolation: The caller's actor; leave the default.
///   - operation: Reads the state without modifying it.
///   - predicate: Returns whether an observation is still acceptable.
/// - Returns: The last observation, made when the duration ended.
/// - Throws: ``StabilityViolation`` with the first observation that did not match,
///   cancellation, or an operation error.
/// - Precondition: `duration` is not negative and `pollInterval` is greater than zero.
@discardableResult
public func expectStable<Value: Sendable, Timer: Clock<Duration>>(
    on clock: Timer,
    for duration: Duration,
    pollInterval: Duration = .milliseconds(10),
    isolation: isolated (any Actor)? = #isolation,
    operation: () async throws -> Value,
    matching predicate: (Value) -> Bool
) async throws -> Value {
    precondition(duration >= .zero, "expectStable needs a duration of at least zero")
    precondition(pollInterval > .zero, "expectStable needs a poll interval greater than zero")
    let start = clock.now
    let deadline = start.advanced(by: duration)
    while true {
        try Task.checkCancellation()
        let value = try await operation()
        try Task.checkCancellation()
        guard predicate(value) else {
            throw StabilityViolation(observation: value, elapsed: start.duration(to: clock.now))
        }
        let now = clock.now
        let remaining = now.duration(to: deadline)
        guard remaining > .zero else {
            return value
        }
        try await clock.sleep(until: now.advanced(by: min(pollInterval, remaining)), tolerance: nil)
    }
}
