import Synchronization
import Testing

@testable import SwiftTestCommons

struct WaiterRegistryTests {
    /// Owns a registry the way the coordination types do: inside a lock.
    private final class Owner: Sendable {
        let registry = Mutex(WaiterRegistry<Int>())
        let admissions = Mutex<[WaiterRegistry<Int>.Admission]>([])

        var count: Int { registry.withLock { $0.count } }

        func wait(tag: Int, isSatisfied: Bool = false) async throws {
            try await WaiterRegistry<Int>.suspend { id, continuation in
                let admission = registry.withLock {
                    $0.admit(id, tag: tag, continuation: continuation, isSatisfied: isSatisfied)
                }
                admissions.withLock { $0.append(admission) }
                return admission
            } remove: { id in
                self.registry.withLock { $0.remove(id) }
            }
        }

        func resume(where matches: (Int) -> Bool = { _ in true }) -> [Int] {
            let waiters = registry.withLock { $0.removeAll(where: matches) }
            for waiter in waiters { waiter.resume() }
            return waiters.map(\.tag)
        }
    }

    @Test func `a condition that already holds returns without suspending`() async throws {
        let owner = Owner()
        try await owner.wait(tag: 1, isSatisfied: true)
        #expect(owner.count == 0)
        #expect(owner.admissions.withLock { $0 } == [.satisfied])
    }

    @Test func `a cancelled caller throws without registering, even when the condition holds`() async {
        let owner = Owner()
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            // Cancellation outranks a condition that already holds.
            try await owner.wait(tag: 1, isSatisfied: true)
        }
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(owner.count == 0)
        #expect(owner.admissions.withLock { $0 } == [.cancelled])
    }

    @Test func `only callers whose tag matches are resumed`() async throws {
        let owner = Owner()
        let odd = Task { try await owner.wait(tag: 1) }
        let even = Task { try await owner.wait(tag: 2) }
        try await waitUntil(timeout: .seconds(5)) { owner.count == 2 }
        #expect(owner.registry.withLock { $0.tags.sorted() } == [1, 2])
        #expect(owner.resume { $0.isMultiple(of: 2) } == [2])
        try await even.value
        #expect(owner.count == 1)
        #expect(owner.resume() == [1])
        try await odd.value
        #expect(owner.resume().isEmpty)
        #expect(owner.admissions.withLock { $0 } == [.suspended, .suspended])
    }

    @Test func `callers are removed in registration order, also after one is cancelled`() async throws {
        let owner = Owner()
        var tasks: [Task<Void, any Error>] = []
        for tag in [5, 3, 8, 1, 9, 2, 7] {
            tasks.append(Task { try await owner.wait(tag: tag) })
            try await waitUntil(timeout: .seconds(5)) { owner.count == tasks.count }
        }
        #expect(owner.registry.withLock { $0.tags } == [5, 3, 8, 1, 9, 2, 7])
        let cancelled = tasks.remove(at: 2)
        cancelled.cancel()
        await #expect(throws: CancellationError.self) { try await cancelled.value }
        #expect(owner.resume { !$0.isMultiple(of: 2) } == [5, 3, 1, 9, 7])
        #expect(owner.resume() == [2])
        for task in tasks { try await task.value }
    }

    @Test func `cancelling one caller leaves the others registered`() async throws {
        let owner = Owner()
        let cancelled = Task { try await owner.wait(tag: 1) }
        let kept = Task { try await owner.wait(tag: 2) }
        try await waitUntil(timeout: .seconds(5)) { owner.count == 2 }
        cancelled.cancel()
        await #expect(throws: CancellationError.self) { try await cancelled.value }
        #expect(owner.registry.withLock { $0.tags } == [2])
        #expect(owner.resume() == [2])
        try await kept.value
    }
}
