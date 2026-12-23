import Foundation

/// Slot bookkeeping for stubbed sessions, kept separate from the global pool for testing.
struct RouteTable {
    typealias Handler = StubTraffic.Handler
    private struct Route {
        let owner: UUID
        let handler: Handler
    }

    private var routes: [Route?]
    // Free slots, the longest free first, so a route rests as long as possible before reuse.
    private var free: [Int]

    init(capacity: Int) {
        routes = Array(repeating: nil, count: capacity)
        free = Array(0..<capacity)
    }

    mutating func acquire(owner: UUID, _ handler: @escaping Handler) -> Int? {
        guard !free.isEmpty else { return nil }
        let slot = free.removeFirst()
        routes[slot] = Route(owner: owner, handler: handler)
        return slot
    }

    // Clears the slot only while `owner` still holds it, so a repeated release after
    // invalidation cannot remove a route that another session has since acquired.
    mutating func release(_ slot: Int, owner: UUID) {
        if routes.indices.contains(slot), routes[slot]?.owner == owner {
            routes[slot] = nil
            free.append(slot)
        }
    }

    func handler(for slot: Int) -> Handler? {
        routes.indices.contains(slot) ? routes[slot]?.handler : nil
    }
}
