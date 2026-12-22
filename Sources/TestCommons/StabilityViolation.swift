/// State stopped matching before a required duration ended.
///
/// Thrown by ``expectStable(for:pollInterval:isolation:operation:matching:)``.
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Creating a violation
/// - ``init(observation:elapsed:)``
///
/// ### Reading the failure
/// - ``observation``
/// - ``elapsed``
/// - ``description``
public struct StabilityViolation<Value: Sendable>: Error, CustomStringConvertible {
    /// The first observation that did not match.
    public let observation: Value
    /// How long the state had been observed when it stopped matching.
    public let elapsed: Duration

    /// Creates a violation, for fakes that report the same failure as the package's check.
    /// - Parameters:
    ///   - observation: The first observation that did not match.
    ///   - elapsed: How long the state had been observed when it stopped matching.
    public init(observation: Value, elapsed: Duration) {
        self.observation = observation
        self.elapsed = elapsed
    }

    /// A failure message that includes the offending observation and the elapsed time.
    public var description: String {
        "Condition stopped matching after \(elapsed); observation: \(observation)"
    }
}

extension StabilityViolation: Equatable where Value: Equatable {}
