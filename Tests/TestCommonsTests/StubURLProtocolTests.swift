import Foundation
import Testing

@testable import TestCommons

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

struct StubURLProtocolTests {
    private let url: URL

    init() throws {
        url = try #require(URL(string: "https://example.test/items?page=1"))
    }

    @Test func everyPooledProtocolRoutesItsOwnSlot() {
        #expect(StubURLProtocol.slot == -1)
        #expect(StubURLProtocol.pool.enumerated().allSatisfy { index, type in type.slot == index })
        #expect(Set(StubURLProtocol.pool.map { ObjectIdentifier($0) }).count == StubURLProtocol.pool.count)
    }

    @Test func unroutedRequestsFailInsteadOfReachingTheNetwork() async {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: configuration)
        defer { session.invalidateAndCancel() }
        await #expect {
            try await session.data(from: url)
        } throws: { error in
            (error as? URLError)?.code == .unsupportedURL
        }
    }

    @Test func streamedBodiesAreRecordedAsData() throws {
        var request = URLRequest(url: url)
        request.httpBodyStream = InputStream(data: Data("streamed".utf8))
        #expect(try StubURLProtocol.recordable(request).httpBody == Data("streamed".utf8))
        #expect(try StubURLProtocol.read(InputStream(data: Data())).isEmpty)
    }

    @Test func unreadableBodyStreamsFailInsteadOfTruncating() throws {
        try withTemporaryDirectory { directory in
            let missing = directory.url.appendingPathComponent("missing").path
            let stream = try #require(InputStream(fileAtPath: missing))
            let error = #expect(throws: URLError.self) { try StubURLProtocol.read(stream) }
            #expect(error?.code == .requestBodyStreamExhausted)
        }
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
        let next = StubURLProtocol.redirected(request, to: target, statusCode: statusCode)
        #expect(next.url?.absoluteString == "https://example.test/moved")
        #expect(next.httpMethod == expected)
        #expect(next.httpBody == (method == expected ? request.httpBody : nil))
    }

    @Test func redirectsCanBeFollowedWithoutTheClient() async throws {
        let target = try #require(URL(string: "https://example.test/moved"))
        let traffic = StubTraffic(.script(ScriptedValues([.redirect(to: target), .text("arrived")])))
        let answer = try await StubURLProtocol.answer(
            URLRequest(url: url), followingRedirects: true, with: { try await traffic.answer($0) })
        #expect(answer.request.url == target)
        #expect(traffic.requests.map(\.url) == [url, target])
        guard case .response(let response) = answer.outcome else {
            Issue.record("Expected the response after the redirect")
            return
        }
        #expect(response == .text("arrived"))
    }

    @Test func endlessRedirectsFail() async {
        await #expect {
            try await StubURLProtocol.answer(
                URLRequest(url: url), followingRedirects: true, with: { [url] _ in .redirect(to: url) })
        } throws: { error in
            (error as? URLError)?.code == .httpTooManyRedirects
        }
    }
}
