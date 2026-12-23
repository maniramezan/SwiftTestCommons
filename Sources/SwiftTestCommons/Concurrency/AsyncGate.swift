import Synchronization

/// A one-shot signal that resumes every waiter when opened.
///
/// Cancellation removes only the cancelled waiter. Opening is repeatable, and
/// future waits return immediately. No task is created to deliver cancellation.
///
/// Hold work at a known point by awaiting the gate in the code under test or a fake it
/// calls, wait for it to arrive with ``waitForWaiters(_:timeout:)``, assert the in-between
/// state, then call ``open()``.
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Creating a gate
/// - ``init()``
///
/// ### Waiting and opening
/// - ``wait()``
/// - ``open()``
/// - ``isOpen``
///
/// ### Observing waiters
/// - ``waiterCount``
/// - ``waitForWaiters(_:timeout:)``
public final class AsyncGate: Sendable {
    private struct State {
        var isOpen = false
        var waiters = WaiterRegistry<Void>()
    }
    private let state = Mutex(State())
    private let changes = ChangeSignal()

    /// Creates a closed gate.
    public init() {}

    /// Whether ``open()`` has been called.
    public var isOpen: Bool { state.withLock { $0.isOpen } }

    /// The number of suspended callers, useful for establishing test interleavings.
    public var waiterCount: Int { state.withLock { $0.waiters.count } }

    /// Suspends until opened, or throws when the calling task is cancelled.
    /// - Throws: `CancellationError` if cancellation wins registration or delivery.
    public func wait() async throws(CancellationError) {
        try await WaiterRegistry<Void>.suspend { id, continuation in
            let admission = state.withLock { state in
                let isOpen = state.isOpen
                return state.waiters.admit(id, tag: (), continuation: continuation, isSatisfied: isOpen)
            }
            if admission == .suspended {
                changes.notify()
            }
            return admission
        } remove: { id in
            let waiter = self.state.withLock { $0.waiters.remove(id) }
            if waiter != nil {
                self.changes.notify()
            }
            return waiter
        }
        // Cancellation can arrive after the gate resumed this caller.
        if Task.isCancelled { throw CancellationError() }
    }

    /// Opens the gate permanently and resumes all registered callers in the order they began waiting.
    ///
    /// The resumed tasks then run concurrently unless they share a serial executor.
    public func open() {
        let waiters = state.withLock { state in
            state.isOpen = true
            return state.waiters.removeAll()
        }
        if !waiters.isEmpty {
            changes.notify()
        }
        for waiter in waiters { waiter.resume() }
    }

    /// Waits in real time until at least `count` callers are suspended in ``wait()``.
    ///
    /// Wakes when a caller suspends rather than polling. Callers that arrive after the gate
    /// is opened never suspend, so wait before opening.
    /// - Parameters:
    ///   - count: The nonnegative number of waiters to wait for.
    ///   - timeout: The real-time observation budget.
    /// - Throws: ``ObservationTimeout`` with the last waiter count, or cancellation.
    /// - Precondition: `count` and `timeout` are not negative.
    public func waitForWaiters(_ count: Int, timeout: Duration = .seconds(2)) async throws {
        precondition(count >= 0, "A waiter count cannot be negative")
        _ = try await changes.observe(
            timeout: timeout, operation: { self.waiterCount }, matching: { $0 >= count })
    }
}
