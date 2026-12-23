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

    @Test func `a route without a method matches the exact path and ignores the query`() throws {
        let route = StubRoute("/items/1", .empty())
        #expect(route.method == nil)
        #expect(route.matches(try request("https://example.test/items/1?page=2")))
        #expect(route.matches(try request("https://example.test/items/1", method: "DELETE")))
        #expect(!route.matches(try request("https://example.test/items")))
        #expect(!route.matches(try request("https://example.test/items/12")))
    }

    @Test func `a route's method matches in any case and a request without one counts as GET`() throws {
        let route = StubRoute("post", "/items", .empty())
        #expect(route.matches(try request("https://example.test/items", method: "POST")))
        #expect(!route.matches(try request("https://example.test/items")))
        #expect(StubRoute("GET", "/items", .empty()).matches(try request("https://example.test/items")))
    }

    @Test func `a URL without a path matches the root route`() throws {
        #expect(StubRoute("/", .empty()).matches(try request("https://example.test")))
        #expect(StubRoute("/", .empty()).matches(try request("https://example.test/?page=1")))
    }

    @Test func `a trailing slash makes a different path`() throws {
        let slash = StubRoute("/items/", .empty())
        #expect(slash.matches(try request("https://example.test/items/")))
        #expect(slash.matches(try request("https://example.test/items/?page=2")))
        #expect(!slash.matches(try request("https://example.test/items")))
        #expect(!StubRoute("/items", .empty()).matches(try request("https://example.test/items/")))
    }

    @Test func `paths are compared after percent decoding and resolving relative URLs`() throws {
        #expect(StubRoute("/a b/é", .empty()).matches(try request("https://example.test/a%20b/%C3%A9")))
        let relative = try #require(URL(string: "items/", relativeTo: URL(string: "https://example.test/v1/")))
        #expect(StubRoute("/v1/items/", .empty()).matches(URLRequest(url: relative)))
    }
}
