import Foundation

/// Bookkeeping for the slots that stubbed sessions occupy, without locking or waiting.
struct SlotTable {
    private struct Occupant {
        let owner: UUID
        let handler: StubTraffic.Handler
    }

    private var occupants: [Occupant?]
    // Free slots, the longest free first, so a slot rests as long as possible before reuse.
    private var free: [Int]

    init(capacity: Int) {
        occupants = Array(repeating: nil, count: capacity)
        free = Array(0..<capacity)
    }

    mutating func acquire(owner: UUID, _ handler: @escaping StubTraffic.Handler) -> Int? {
        guard !free.isEmpty else { return nil }
        let slot = free.removeFirst()
        occupants[slot] = Occupant(owner: owner, handler: handler)
        return slot
    }

    // Clears the slot only while `owner` still holds it, so a repeated release after
    // invalidation cannot evict a session that has since acquired the slot.
    mutating func release(_ slot: Int, owner: UUID) {
        if occupants.indices.contains(slot), occupants[slot]?.owner == owner {
            occupants[slot] = nil
            free.append(slot)
        }
    }

    func handler(for slot: Int) -> StubTraffic.Handler? {
        occupants.indices.contains(slot) ? occupants[slot]?.handler : nil
    }
}
