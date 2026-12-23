import Foundation
import Synchronization

/// Hands out a bounded number of slots, making callers wait while all of them are taken.
///
/// A slot connects one pooled ``StubURLProtocol`` class to the session that currently owns it.
final class SlotRegistry: Sendable {
    /// The slots of the pooled protocol classes, shared by every stubbed session in the process.
    static let shared = SlotRegistry(capacity: StubURLProtocol.pool.count)

    private let table: Mutex<SlotTable>
    private let releases = ChangeSignal()

    init(capacity: Int) {
        table = Mutex(SlotTable(capacity: capacity))
    }

    /// Claims a slot, waiting up to `timeout` for another owner to release one.
    /// - Throws: ``StubbedURLSession/PoolExhausted`` when none becomes free in time, or cancellation.
    func acquire(
        owner: UUID, waitingUpTo timeout: Duration, _ handler: @escaping StubTraffic.Handler
    ) async throws -> Int {
        let slot: Int?
        do {
            slot = try await releases.observe(
                timeout: timeout, operation: { self.table.withLock { $0.acquire(owner: owner, handler) } },
                matching: { $0 != nil })
        } catch is ObservationTimeout<Int?> {
            slot = nil
        }
        guard let slot else { throw StubbedURLSession.PoolExhausted() }
        return slot
    }

    func release(_ slot: Int, owner: UUID) {
        table.withLock { $0.release(slot, owner: owner) }
        releases.notify()
    }

    func handler(for slot: Int) -> StubTraffic.Handler? {
        table.withLock { $0.handler(for: slot) }
    }
}
