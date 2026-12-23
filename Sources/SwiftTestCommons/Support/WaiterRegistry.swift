import Foundation

/// Continuations of suspended callers in registration order, each removable on its own.
///
/// The coordination types keep a registry inside the state their own lock protects and call
/// its mutating members while holding that lock. Continuations are always resumed after the
/// lock is released, and no task is created to deliver cancellation.
struct WaiterRegistry<Tag: Sendable> {
    /// Resumed with whether the wait succeeded; a cancelled wait resumes with a failure.
    typealias Continuation = CheckedContinuation<Result<Void, CancellationError>, Never>

    /// What happened when a caller asked to suspend.
    enum Admission: Equatable {
        /// The caller was registered and stays suspended until it is resumed or cancelled.
        case suspended
        /// The awaited condition already holds, so the caller continues immediately.
        case satisfied
        /// The caller's task is already cancelled, so nothing was registered.
        case cancelled
    }

    /// A suspended caller and the owner's note about what it waits for.
    struct Waiter {
        fileprivate let id: UUID
        let tag: Tag
        fileprivate let continuation: Continuation

        /// Lets the caller continue. Call this once, after releasing the owner's lock.
        func resume() {
            continuation.resume(returning: .success(()))
        }
    }

    private var waiters: [Waiter] = []

    /// The number of suspended callers.
    var count: Int { waiters.count }

    /// The owners' notes for every suspended caller, in registration order.
    var tags: [Tag] { waiters.map(\.tag) }

    /// Registers a caller unless its task is cancelled or its condition already holds.
    ///
    /// Call this from the suspending task while holding the owner's lock, so the cancellation
    /// check, the condition, and the registration are one atomic step.
    mutating func admit(_ id: UUID, tag: Tag, continuation: Continuation, isSatisfied: Bool) -> Admission {
        if Task.isCancelled { return .cancelled }
        if isSatisfied { return .satisfied }
        waiters.append(Waiter(id: id, tag: tag, continuation: continuation))
        return .suspended
    }

    /// Removes one caller, returning it when it was still registered.
    mutating func remove(_ id: UUID) -> Waiter? {
        waiters.firstIndex { $0.id == id }.map { waiters.remove(at: $0) }
    }

    /// Removes every caller whose tag matches, returning them in registration order for resumption
    /// outside the lock.
    mutating func removeAll(where matches: (Tag) -> Bool = { _ in true }) -> [Waiter] {
        let removed = waiters.filter { matches($0.tag) }
        waiters.removeAll { matches($0.tag) }
        return removed
    }

    /// Suspends the caller until it is resumed, or throws on cancellation.
    ///
    /// - Parameters:
    ///   - admit: Takes the owner's lock and calls ``admit(_:tag:continuation:isSatisfied:)``.
    ///   - remove: Takes the owner's lock and calls ``remove(_:)`` when the caller is cancelled.
    /// - Throws: `CancellationError` when cancellation wins registration or delivery.
    static func suspend(
        admit: (UUID, Continuation) -> Admission,
        remove: @Sendable (UUID) -> Waiter?
    ) async throws(CancellationError) {
        let id = UUID()
        let result = await withTaskCancellationHandler {
            await withCheckedContinuation { (continuation: Continuation) in
                switch admit(id, continuation) {
                case .suspended: break
                case .satisfied: continuation.resume(returning: .success(()))
                case .cancelled: continuation.resume(returning: .failure(CancellationError()))
                }
            }
        } onCancel: {
            remove(id)?.continuation.resume(returning: .failure(CancellationError()))
        }
        try result.get()
    }
}
