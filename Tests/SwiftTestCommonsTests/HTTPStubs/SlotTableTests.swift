import Foundation
import Testing

@testable import SwiftTestCommons

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

struct SlotTableTests {
    private let url: URL

    init() throws {
        url = try #require(URL(string: "https://example.test/items?page=1"))
    }

    @Test func `a full table refuses owners, reuses released slots, and ignores stale releases`() async throws {
        var table = SlotTable(capacity: 2)
        let first = UUID()
        let second = UUID()
        let third = UUID()
        #expect(table.acquire(owner: first) { _ in .text("first") } == 0)
        #expect(table.acquire(owner: second) { _ in .text("second") } == 1)
        #expect(table.acquire(owner: third) { _ in .text("third") } == nil)
        table.release(0, owner: first)
        #expect(table.acquire(owner: third) { _ in .text("third") } == 0)
        table.release(0, owner: first)
        table.release(7, owner: third)
        let handler = try #require(table.handler(for: 0))
        guard case .response(let response) = try await handler(URLRequest(url: url)) else {
            Issue.record("Expected the response of the slot's owner")
            return
        }
        #expect(response.body == Data("third".utf8))
        #expect(table.handler(for: -1) == nil)
        #expect(StubbedURLSession.maxConcurrentSessions == 64)
        #expect(StubbedURLSession.PoolExhausted() == StubbedURLSession.PoolExhausted())
    }

    @Test func `the slot that has been free the longest is reused first`() {
        var table = SlotTable(capacity: 3)
        let owner = UUID()
        #expect(table.acquire(owner: owner) { _ in .empty() } == 0)
        table.release(0, owner: owner)
        #expect(table.acquire(owner: owner) { _ in .empty() } == 1)
        #expect(table.acquire(owner: owner) { _ in .empty() } == 2)
        #expect(table.acquire(owner: owner) { _ in .empty() } == 0)
    }
}
