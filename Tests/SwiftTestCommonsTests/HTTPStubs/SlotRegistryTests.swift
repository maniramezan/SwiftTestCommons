import Foundation
import Testing

@testable import SwiftTestCommons

struct SlotRegistryTests {
    @Test func `a full registry throws when no slot is released in time`() async throws {
        let registry = SlotRegistry(capacity: 1)
        #expect(try await registry.acquire(owner: UUID(), waitingUpTo: .zero) { _ in .empty() } == 0)
        await #expect(throws: StubbedURLSession.PoolExhausted()) {
            try await registry.acquire(owner: UUID(), waitingUpTo: .zero) { _ in .empty() }
        }
    }

    @Test func `a waiting owner takes the slot that is released`() async throws {
        let registry = SlotRegistry(capacity: 1)
        let first = UUID()
        _ = try await registry.acquire(owner: first, waitingUpTo: .zero) { _ in .empty() }
        let waiting = Task {
            try await registry.acquire(owner: UUID(), waitingUpTo: .seconds(30)) { _ in .empty() }
        }
        registry.release(0, owner: first)
        #expect(try await waiting.value == 0)
        #expect(registry.handler(for: 0) != nil)
    }

    @Test func `cancelling the task ends the wait for a slot`() async throws {
        let registry = SlotRegistry(capacity: 0)
        let waiting = Task {
            try await registry.acquire(owner: UUID(), waitingUpTo: .seconds(30)) { _ in .empty() }
        }
        waiting.cancel()
        await #expect(throws: CancellationError.self) { try await waiting.value }
    }
}
