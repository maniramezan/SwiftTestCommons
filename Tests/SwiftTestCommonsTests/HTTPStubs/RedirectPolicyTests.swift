import Foundation
import Testing

@testable import SwiftTestCommons

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

struct RedirectPolicyTests {
    private let url: URL

    init() throws {
        url = try #require(URL(string: "https://example.test/items?page=1"))
    }

    private func redirected(_ request: URLRequest, to location: String, statusCode: Int = 302) throws -> URLRequest {
        RedirectPolicy.redirected(request, to: try #require(URL(string: location)), statusCode: statusCode)
    }

    @Test(arguments: [
        (301, "GET", "GET"), (301, "POST", "GET"), (301, "PUT", "PUT"), (301, "HEAD", "HEAD"),
        (302, "GET", "GET"), (302, "POST", "GET"), (302, "PATCH", "PATCH"), (302, "DELETE", "DELETE"),
        (303, "GET", "GET"), (303, "POST", "GET"), (303, "PUT", "GET"), (303, "HEAD", "GET"),
        (307, "POST", "POST"), (307, "HEAD", "HEAD"), (308, "POST", "POST"), (308, "PUT", "PUT"),
    ])
    func `a redirect uses the method that URLSession would use for its status code`(
        statusCode: Int, method: String, expected: String
    ) throws {
        var request = URLRequest(url: url)
        request.httpMethod = method
        #expect(try redirected(request, to: "/moved", statusCode: statusCode).httpMethod == expected)
    }

    @Test(arguments: [(302, false), (303, false), (307, true), (308, true)])
    func `a redirect drops the body and its headers only when the method changes to GET`(
        statusCode: Int, keepsBody: Bool
    ) throws {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = Data("payload".utf8)
        for field in ["Content-Type", "Content-Length", "Content-Language"] {
            request.setValue("example", forHTTPHeaderField: field)
        }
        let next = try redirected(request, to: "/moved", statusCode: statusCode)
        #expect(next.httpBody == (keepsBody ? request.httpBody : nil))
        #expect(next.value(forHTTPHeaderField: "Content-Type") == (keepsBody ? "example" : nil))
        #expect(next.value(forHTTPHeaderField: "Content-Length") == (keepsBody ? "example" : nil))
        #expect(next.value(forHTTPHeaderField: "Content-Language") == "example")
    }

    @Test(arguments: [
        ("/relative", true), ("https://EXAMPLE.test:443/path", true),
        ("https://example.test:444/path", false), ("http://example.test/path", false),
        ("https://api.example.test/path", false),
    ])
    func `redirects always drop credentials, and drop cookies and Origin when the origin changes`(
        location: String, sameOrigin: Bool
    ) throws {
        var request = URLRequest(url: url)
        for field in ["Authorization", "Proxy-Authorization", "Origin", "Cookie", "Host", "Accept"] {
            request.setValue("example", forHTTPHeaderField: field)
        }
        let next = try redirected(request, to: location, statusCode: 307)
        #expect(next.value(forHTTPHeaderField: "Authorization") == nil)
        #expect(next.value(forHTTPHeaderField: "Proxy-Authorization") == nil)
        #expect(next.value(forHTTPHeaderField: "Origin") == (sameOrigin ? "example" : nil))
        #expect(next.value(forHTTPHeaderField: "Cookie") == (sameOrigin ? "example" : nil))
        for field in ["Host", "Accept"] {
            #expect(next.value(forHTTPHeaderField: field) == "example")
        }
    }

    @Test(arguments: [
        ("/moved", "https://example.test/moved#part"), ("next", "https://example.test/a/next#part"),
        ("../up?q=1", "https://example.test/up?q=1#part"), ("//other.test/x", "https://other.test/x#part"),
        ("/moved#own", "https://example.test/moved#own"), ("http://other.test/", "http://other.test/#part"),
    ])
    func `a location resolves against the request and inherits its fragment unless it has one`(
        location: String, expected: String
    ) throws {
        let request = URLRequest(url: try #require(URL(string: "https://example.test/a/b#part")))
        #expect(try redirected(request, to: location).url?.absoluteString == expected)
    }

    @Test func `a location with its own base URL resolves against that base`() throws {
        let location = try #require(URL(string: "moved", relativeTo: URL(string: "https://other.test/a/")))
        let next = RedirectPolicy.redirected(URLRequest(url: url), to: location, statusCode: 302)
        #expect(next.url?.absoluteString == "https://other.test/a/moved")
    }

    @Test func `only status codes 301, 302, 303, 307, and 308 are followed`() {
        #expect((300...399).filter(RedirectPolicy.isFollowed) == [301, 302, 303, 307, 308])
    }
}
