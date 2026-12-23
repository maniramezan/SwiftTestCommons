import Synchronization

/// Records sendable values in the order calls arrive.
///
/// Recording is synchronous and thread-safe, so the same recorder works inside `async`
/// dependencies, synchronous closures, and delegate callbacks without a task that could
/// reorder calls. Concurrent callers have no guaranteed order among themselves.
///
/// ```swift
/// let recorder = CallRecorder<String>()
/// let onEvent: @Sendable (String) -> Void = { recorder.record($0) }
/// ```
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Creating a recorder
/// - ``init()``
///
/// ### Recording calls
/// - ``record(_:)``
/// - ``reset()``
///
/// ### Inspecting calls
/// - ``calls``
/// - ``callCount``
/// - ``lastCall``
/// - ``waitForCalls(_:timeout:)``
public final class CallRecorder<Value: Sendable>: Sendable {
    private let recorded = Mutex<[Value]>([])
    private let changes = ChangeSignal()

    /// Creates an empty recorder.
    public init() {}

    /// The recorded values in arrival order.
    ///
    /// The array is a snapshot; later calls to ``record(_:)`` do not change it.
    public var calls: [Value] { recorded.withLock { $0 } }

    /// The number of recorded calls.
    public var callCount: Int { recorded.withLock { $0.count } }

    /// The most recently recorded value, or `nil` before the first call.
    public var lastCall: Value? { recorded.withLock { $0.last } }

    /// Appends a value to the call history.
    /// - Parameter value: The argument or event to record.
    public func record(_ value: Value) {
        recorded.withLock { $0.append(value) }
        changes.notify()
    }

    /// Clears the history. Pending ``waitForCalls(_:timeout:)`` calls observe the new history.
    public func reset() {
        recorded.withLock { $0.removeAll() }
        changes.notify()
    }

    /// Waits in real time until at least `count` calls have been recorded.
    ///
    /// Wakes when a call is recorded rather than polling.
    /// - Parameters:
    ///   - count: The nonnegative minimum number of calls.
    ///   - timeout: The real-time observation budget.
    /// - Returns: A snapshot containing at least `count` calls.
    /// - Throws: ``ObservationTimeout`` with the last history, or cancellation.
    /// - Precondition: `count` and `timeout` are not negative.
    @discardableResult
    public func waitForCalls(_ count: Int, timeout: Duration = .seconds(2)) async throws -> [Value] {
        precondition(count >= 0, "A call count cannot be negative")
        return try await changes.observe(
            timeout: timeout, operation: { self.calls }, matching: { $0.count >= count })
    }
}
