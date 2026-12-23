import Foundation
import Testing

@testable import SwiftTestCommons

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
