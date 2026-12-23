/// Values collected while observing a stream, including its stopping reason.
///
/// Returned by ``observeStream(_:maxCount:timeout:until:)``.
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Creating an observation
/// - ``init(values:end:)``
///
/// ### Reading the result
/// - ``values``
/// - ``end``
/// - ``End``
public struct StreamObservation<Element: Sendable>: Sendable {
    /// Why observation stopped.
    ///
    /// ## Topics
    ///
    /// ### Stopping reasons
    /// - ``matched``
    /// - ``limitReached``
    /// - ``finished``
    /// - ``timedOut``
    public enum End: Sendable, Hashable, CaseIterable {
        /// The supplied predicate accepted an event.
        case matched
        /// The event budget was consumed.
        case limitReached
        /// The source finished before matching or reaching the limit.
        case finished
        /// The monotonic deadline expired.
        case timedOut
    }
    /// Events in delivery order, including a matching event when present.
    public let values: [Element]
    /// The reason observation stopped.
    public let end: End

    /// Creates an observation, for fakes that return the same result as the package's observer.
    /// - Parameters:
    ///   - values: Events in delivery order.
    ///   - end: The reason observation stopped.
    public init(values: [Element], end: End) {
        self.values = values
        self.end = end
    }
}

extension StreamObservation: Equatable where Element: Equatable {}
extension StreamObservation: Hashable where Element: Hashable {}
