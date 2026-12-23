import Foundation
import Testing

@testable import SwiftTestCommons

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

// Except for cookies, expectations match what `URLSession` on macOS sent to a real local server.
extension StubbedURLSessionTests {
    struct Redirects {
        private let url: URL

        init() throws {
            url = try #require(URL(string: "https://example.test/a/start"))
        }

        private func redirect(to location: String, statusCode: Int = 302) throws -> StubOutcome {
            .redirect(to: try #require(URL(string: location)), statusCode: statusCode)
        }

        @Test(arguments: [
            ("https://example.test/end", true), ("https://example.test:8443/end", false),
            ("https://other.test/end", false),
        ])
        func `a redirect always drops credentials, and drops cookies when the origin changes`(
            location: String, sameOrigin: Bool
        ) async throws {
            try await withStubbedURLSession(outcomes: [try redirect(to: location), .text("arrived")]) { stub in
                var request = URLRequest(url: url)
                for field in ["Authorization", "Proxy-Authorization", "Origin", "Cookie", "X-Key"] {
                    request.setValue("a=b", forHTTPHeaderField: field)
                }
                let (data, response) = try await stub.session.data(for: request)
                #expect(String(decoding: data, as: UTF8.self) == "arrived")
                #expect(response.url?.absoluteString == location)
                #expect(stub.requests.first?.value(forHTTPHeaderField: "Authorization") == "a=b")
                #expect(stub.requests.first?.value(forHTTPHeaderField: "Cookie") == "a=b")
                let next = try #require(stub.lastRequest)
                #expect(next.url?.absoluteString == location)
                #expect(next.value(forHTTPHeaderField: "Authorization") == nil)
                #expect(next.value(forHTTPHeaderField: "Proxy-Authorization") == nil)
                #expect(next.value(forHTTPHeaderField: "Origin") == (sameOrigin ? "a=b" : nil))
                #expect(next.value(forHTTPHeaderField: "Cookie") == (sameOrigin ? "a=b" : nil))
                #expect(next.value(forHTTPHeaderField: "X-Key") == "a=b")
            }
        }

        #if !canImport(FoundationNetworking)
            // FoundationNetworking does not expose session-level headers to custom protocols.
            @Test func `headers set on the session configuration are sent to every origin`() async throws {
                let configuration = URLSessionConfiguration.ephemeral
                let headers = ["Authorization": "Bearer session", "Cookie": "a=b"]
                configuration.httpAdditionalHeaders = headers
                let outcomes = [try redirect(to: "https://other.test/end"), .empty()]
                try await withStubbedURLSession(outcomes: outcomes, configuration: configuration) { stub in
                    _ = try await stub.session.data(from: url)
                    #expect(stub.requestCount == 2)
                    for (field, value) in headers {
                        #expect(stub.requests.allSatisfy { $0.value(forHTTPHeaderField: field) == value })
                    }
                }
            }
        #endif

        private final class RecordsRedirects: NSObject, URLSessionTaskDelegate {
            let proposed = CallRecorder<URLRequest>()

            func urlSession(
                _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void
            ) {
                proposed.record(request)
                completionHandler(request)
            }
        }

        @Test func `the redirect delegate is consulted on Apple platforms only`() async throws {
            try await withStubbedURLSession(outcomes: [try redirect(to: "/end"), .text("arrived")]) { stub in
                let delegate = RecordsRedirects()
                let session = URLSession(configuration: stub.configuration, delegate: delegate, delegateQueue: nil)
                defer { session.invalidateAndCancel() }
                let (data, _) = try await session.data(from: url)
                #expect(String(decoding: data, as: UTF8.self) == "arrived")
                #expect(stub.requestCount == 2)
                #if canImport(FoundationNetworking)
                    #expect(delegate.proposed.calls.isEmpty)
                #else
                    #expect(delegate.proposed.calls.map(\.url?.path) == ["/end"])
                #endif
            }
        }

        @Test(arguments: [
            (301, "POST", "GET"), (302, "POST", "GET"), (303, "POST", "GET"), (307, "POST", "POST"),
            (308, "POST", "POST"), (301, "PUT", "PUT"), (302, "PUT", "PUT"), (303, "PUT", "GET"),
        ])
        func `the redirect status code decides whether the method and body are kept`(
            statusCode: Int, method: String, expected: String
        ) async throws {
            let outcomes = [try redirect(to: "/end", statusCode: statusCode), .empty()]
            try await withStubbedURLSession(outcomes: outcomes) { stub in
                var request = URLRequest(url: url)
                request.httpMethod = method
                request.setValue("text/csv", forHTTPHeaderField: "Content-Type")
                request.httpBody = Data("payload".utf8)
                _ = try await stub.session.data(for: request)
                #expect(stub.requests.map(\.httpMethod) == [method, expected])
                let keepsBody = method == expected
                #expect(stub.lastRequest?.httpBody == (keepsBody ? Data("payload".utf8) : nil))
                #expect(stub.lastRequest?.value(forHTTPHeaderField: "Content-Type") == (keepsBody ? "text/csv" : nil))
            }
        }

        @Test func `a 303 redirect turns HEAD into GET`() async throws {
            try await withStubbedURLSession(outcomes: [try redirect(to: "/end", statusCode: 303), .empty()]) { stub in
                var request = URLRequest(url: url)
                request.httpMethod = "HEAD"
                _ = try await stub.session.data(for: request)
                #expect(stub.requests.map(\.httpMethod) == ["HEAD", "GET"])
            }
        }

        @Test func `each relative location resolves against the URL of the previous hop`() async throws {
            let outcomes = [
                try redirect(to: "next"), try redirect(to: "/root"), try redirect(to: "//other.test/b/c"),
                try redirect(to: "../up?q=1"), .text("arrived"),
            ]
            try await withStubbedURLSession(outcomes: outcomes) { stub in
                let (data, response) = try await stub.session.data(from: url)
                #expect(String(decoding: data, as: UTF8.self) == "arrived")
                #expect(response.url?.absoluteString == "https://other.test/up?q=1")
                #expect(
                    stub.requests.map(\.url?.absoluteString) == [
                        "https://example.test/a/start", "https://example.test/a/next", "https://example.test/root",
                        "https://other.test/b/c", "https://other.test/up?q=1",
                    ])
                #expect(stub.unexpectedRequests.isEmpty)
            }
        }

        @Test func `twenty redirects are followed and the next one fails`() async throws {
            let hops = Array(repeating: try redirect(to: "/again"), count: RedirectPolicy.maxRedirects)
            try await withStubbedURLSession(outcomes: hops + [.text("arrived")]) { stub in
                let (data, _) = try await stub.session.data(from: url)
                #expect(String(decoding: data, as: UTF8.self) == "arrived")
                #expect(stub.requestCount == 21)
            }
            try await withStubbedURLSession(outcomes: hops, exhaustion: .repeatLast) { stub in
                let error = await #expect(throws: URLError.self) { try await stub.session.data(from: url) }
                #expect(error?.code == .httpTooManyRedirects)
                #expect(stub.requestCount == 21)
            }
        }

        @Test(arguments: [300, 304, 305])
        func `status codes 300, 304, and 305 are delivered with their Location header`(statusCode: Int) async throws {
            try await withStubbedURLSession(outcomes: [try redirect(to: "/end", statusCode: statusCode)]) { stub in
                let (_, response) = try await stub.session.data(from: url)
                let http = try #require(response as? HTTPURLResponse)
                #expect(http.statusCode == statusCode)
                #expect(http.value(forHTTPHeaderField: "Location") == "/end")
                #expect(stub.requestCount == 1)
            }
        }
    }
}
