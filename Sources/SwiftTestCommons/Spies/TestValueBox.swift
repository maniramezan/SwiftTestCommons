import Synchronization

/// Synchronous, thread-safe storage for dependency spies and callback state.
///
/// Values must be sendable so reading a reference cannot bypass its isolation. To keep a
/// history of calls rather than one current value, use ``CallRecorder``.
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Creating a box
/// - ``init(_:)``
///
/// ### Accessing state
/// - ``get()``
/// - ``set(_:)``
/// - ``withValue(_:)``
///
/// ### Waiting for state
/// - ``waitForValue(timeout:matching:)``
public final class TestValueBox<Value: Sendable>: Sendable {
    private let storage: Mutex<Value>
    private let changes = ChangeSignal()

    /// Creates a box containing the initial value.
    /// - Parameter value: The initial state to share between callbacks.
    public init(_ value: Value) {
        storage = Mutex(value)
    }

    /// Reads the current value under the lock.
    ///
    /// A separate read followed by ``set(_:)`` is not an atomic update.
    /// Use ``withValue(_:)`` for read-modify-write operations.
    /// - Returns: The value at the moment the lock is acquired.
    public func get() -> Value {
        storage.withLock { $0 }
    }

    /// Replaces the stored value under the lock.
    /// - Parameter value: The replacement state.
    public func set(_ value: Value) {
        storage.withLock { $0 = value }
        changes.notify()
    }

    /// Reads and modifies the value in one critical section.
    ///
    /// Do not call this box's methods from `body`; the lock is not recursive.
    /// The closure runs synchronously and must not suspend. If it throws, the
    /// lock is released and any mutations made before the error remain.
    ///
    /// - Parameter body: A synchronous operation with exclusive access to the value.
    /// - Returns: The result returned by `body`.
    /// - Throws: Any error thrown by `body`.
    @discardableResult
    public func withValue<Output, Failure: Error>(
        _ body: (inout Value) throws(Failure) -> Output
    ) throws(Failure) -> Output {
        // A throwing body may already have changed the value, so waiters always look again.
        defer { changes.notify() }
        return try storage.withLock { value throws(Failure) in try body(&value) }
    }

    /// Waits in real time until the value satisfies a predicate.
    ///
    /// Wakes when ``set(_:)`` or ``withValue(_:)`` runs rather than polling.
    /// - Parameters:
    ///   - timeout: The real-time observation budget.
    ///   - predicate: Returns whether the value satisfies the condition.
    /// - Returns: The first matching value observed.
    /// - Throws: ``ObservationTimeout`` with the last value, or cancellation.
    /// - Precondition: `timeout` is not negative.
    @discardableResult
    public func waitForValue(
        timeout: Duration = .seconds(2), matching predicate: @Sendable (Value) -> Bool
    ) async throws -> Value {
        try await changes.observe(timeout: timeout, operation: { self.get() }, matching: predicate)
    }
}
