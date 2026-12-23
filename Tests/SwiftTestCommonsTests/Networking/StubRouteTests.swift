import Foundation
import Testing
import SwiftTestCommons

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

struct StubRouteTests {
    private func request(_ url: String, method: String? = nil) throws -> URLRequest {
        var request = URLRequest(url: try #require(URL(string: url)))
        request.httpMethod = method
        return request
    }

    @Test func pathsMatchExactlyWithoutTheQuery() throws {
        let route = StubRoute("/items/1", .empty())
        #expect(route.method == nil)
        #expect(route.matches(try request("https://example.test/items/1?page=2")))
        #expect(route.matches(try request("https://example.test/items/1", method: "DELETE")))
        #expect(!route.matches(try request("https://example.test/items")))
        #expect(!route.matches(try request("https://example.test/items/12")))
    }

    @Test func methodsMatchWithoutRegardToCase() throws {
        let route = StubRoute("post", "/items", .empty())
        #expect(route.matches(try request("https://example.test/items", method: "POST")))
        #expect(!route.matches(try request("https://example.test/items")))
        #expect(StubRoute("GET", "/items", .empty()).matches(try request("https://example.test/items")))
    }

    @Test func aMissingPathMatchesTheRoot() throws {
        #expect(StubRoute("/", .empty()).matches(try request("https://example.test")))
    }
}
