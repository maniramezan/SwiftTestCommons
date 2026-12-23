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

    @Test(arguments: [
        (301, "POST", "GET"), (302, "POST", "GET"), (302, "PUT", "PUT"), (303, "PUT", "GET"),
        (303, "HEAD", "HEAD"), (307, "POST", "POST"), (308, "POST", "POST"), (302, "GET", "GET"),
    ])
    func redirectsUseTheMethodClientsUse(statusCode: Int, method: String, expected: String) throws {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.httpBody = Data("payload".utf8)
        let target = try #require(URL(string: "/moved"))
        let next = RedirectPolicy.redirected(request, to: target, statusCode: statusCode)
        #expect(next.url?.absoluteString == "https://example.test/moved")
        #expect(next.httpMethod == expected)
        #expect(next.httpBody == (method == expected ? request.httpBody : nil))
    }

    @Test(arguments: [
        ("/relative", true), ("https://EXAMPLE.test:443/path", true),
        ("https://example.test:444/path", false), ("http://example.test/path", false),
        ("https://api.example.test/path", false),
    ])
    func credentialsStayWithinTheOrigin(location: String, sameOrigin: Bool) throws {
        var request = URLRequest(url: url)
        let fields = ["Authorization", "Proxy-Authorization", "Cookie", "Host"]
        for field in fields { request.setValue("example", forHTTPHeaderField: field) }
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let target = try #require(URL(string: location))
        let next = RedirectPolicy.redirected(request, to: target, statusCode: 307)
        for field in fields {
            #expect(next.value(forHTTPHeaderField: field) == (sameOrigin ? "example" : nil))
        }
        #expect(next.value(forHTTPHeaderField: "Accept") == "application/json")
    }
}
