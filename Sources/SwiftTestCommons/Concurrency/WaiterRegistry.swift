import Foundation

/// Continuations of suspended callers, keyed so a cancelled caller removes only itself.
///
/// The coordination types keep a registry inside the state their own lock protects and call
/// its mutating members while holding that lock. Continuations are always resumed after the
/// lock is released, and no task is created to deliver cancellation.
struct WaiterRegistry<Tag: Sendable> {
    typealias Continuation = CheckedContinuation<Void, any Error>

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
        let tag: Tag
        let continuation: Continuation
    }

    private var waiters: [UUID: Waiter] = [:]

    /// The number of suspended callers.
    var count: Int { waiters.count }

    /// The owners' notes for every suspended caller, in no particular order.
    var tags: [Tag] { waiters.values.map(\.tag) }

    /// Registers a caller unless its task is cancelled or its condition already holds.
    ///
    /// Call this from the suspending task while holding the owner's lock, so the cancellation
    /// check, the condition, and the registration are one atomic step.
    mutating func admit(_ id: UUID, tag: Tag, continuation: Continuation, isSatisfied: Bool) -> Admission {
        if Task.isCancelled { return .cancelled }
        if isSatisfied { return .satisfied }
        waiters[id] = Waiter(tag: tag, continuation: continuation)
        return .suspended
    }

    /// Removes one caller, returning its continuation when it was still registered.
    mutating func remove(_ id: UUID) -> Continuation? {
        waiters.removeValue(forKey: id)?.continuation
    }

    /// Removes every caller whose tag matches, returning them for resumption outside the lock.
    mutating func removeAll(where matches: (Tag) -> Bool = { _ in true }) -> [Waiter] {
        let removed = waiters.filter { matches($0.value.tag) }
        for id in removed.keys { waiters.removeValue(forKey: id) }
        return Array(removed.values)
    }

    /// Suspends the caller until its continuation is resumed, or throws on cancellation.
    ///
    /// - Parameters:
    ///   - admit: Takes the owner's lock and calls ``admit(_:tag:continuation:isSatisfied:)``.
    ///   - remove: Takes the owner's lock and calls ``remove(_:)`` when the caller is cancelled.
    /// - Throws: `CancellationError` when cancellation wins registration or delivery.
    static func suspend(
        admit: (UUID, Continuation) -> Admission,
        remove: @Sendable (UUID) -> Continuation?
    ) async throws {
        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: Continuation) in
                switch admit(id, continuation) {
                case .suspended: break
                case .satisfied: continuation.resume()
                case .cancelled: continuation.resume(throwing: CancellationError())
                }
            }
        } onCancel: {
            remove(id)?.resume(throwing: CancellationError())
        }
    }
}
