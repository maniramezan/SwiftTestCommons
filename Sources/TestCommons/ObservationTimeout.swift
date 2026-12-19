/// A condition did not match before its deadline.
///
/// Thrown by ``waitUntil(timeout:pollInterval:isolation:operation:matching:)`` and by the
/// change-driven waits on the package's coordination types and test doubles.
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Creating a timeout
/// - ``init(lastObservation:)``
///
/// ### Reading the failure
/// - ``lastObservation``
/// - ``description``
public struct ObservationTimeout<Value: Sendable>: Error, CustomStringConvertible {
    /// The most recent value observed before the deadline.
    public let lastObservation: Value

    /// Creates a timeout, for fakes that report the same failure as the package's waits.
    /// - Parameter lastObservation: The most recent value observed before the deadline.
    public init(lastObservation: Value) {
        self.lastObservation = lastObservation
    }

    /// A failure message that includes the last observed value.
    public var description: String {
        "Condition did not match before the deadline; last observation: \(lastObservation)"
    }
}

extension ObservationTimeout: Equatable where Value: Equatable {}
