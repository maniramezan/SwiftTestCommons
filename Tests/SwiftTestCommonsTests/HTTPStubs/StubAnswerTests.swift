import Foundation
import Testing

@testable import SwiftTestCommons

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

struct StubAnswerTests {
    private let url: URL
    private let target: URL

    init() throws {
        url = try #require(URL(string: "https://example.test/items?page=1"))
        target = try #require(URL(string: "https://example.test/moved"))
    }

    @Test func `a followed redirect resolves to the next answer and records both requests`() async throws {
        let traffic = StubTraffic(.script(ScriptedValues([.redirect(to: target), .text("arrived")])))
        let answer = try await StubAnswer.resolve(
            URLRequest(url: url), followingRedirects: true, with: { try await traffic.answer($0) })
        #expect(answer.request.url == target)
        #expect(traffic.requests.map(\.url) == [url, target])
        guard case .response(let response) = answer.outcome else {
            Issue.record("Expected the response after the redirect")
            return
        }
        #expect(response.body == Data("arrived".utf8))
    }

    @Test(arguments: [(302, false), (304, true)])
    func `a redirect is returned when following is off or its status code is not followed`(
        statusCode: Int, followingRedirects: Bool
    ) async throws {
        let answer = try await StubAnswer.resolve(
            URLRequest(url: url), followingRedirects: followingRedirects,
            with: { [target] _ in .redirect(to: target, statusCode: statusCode) })
        #expect(answer.request.url == url)
        guard case .redirect(target, statusCode) = answer.outcome else {
            Issue.record("Expected the redirect itself")
            return
        }
    }

    @Test func `an endless redirect loop fails after the redirect limit`() async {
        let requests = CallRecorder<URLRequest>()
        await #expect {
            try await StubAnswer.resolve(
                URLRequest(url: url), followingRedirects: true,
                with: { [url] in
                    requests.record($0)
                    return .redirect(to: url)
                })
        } throws: { error in
            (error as? URLError)?.code == .httpTooManyRedirects
        }
        #expect(requests.callCount == RedirectPolicy.maxRedirects + 1)
    }
}
