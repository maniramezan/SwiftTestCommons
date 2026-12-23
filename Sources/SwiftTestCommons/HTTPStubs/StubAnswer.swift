import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// An outcome and the request it answers, which differs from the original after a redirect.
struct StubAnswer: Sendable {
    let request: URLRequest
    let outcome: StubOutcome

    /// Asks the handler for an outcome, following redirects here when the client cannot.
    static func resolve(
        _ original: URLRequest, followingRedirects: Bool, with handler: StubTraffic.Handler
    ) async throws -> StubAnswer {
        var request = original
        for _ in 0...RedirectPolicy.maxRedirects {
            let outcome = try await handler(request)
            guard followingRedirects, case .redirect(let location, let statusCode) = outcome,
                RedirectPolicy.isFollowed(statusCode: statusCode)
            else {
                return StubAnswer(request: request, outcome: outcome)
            }
            try Task.checkCancellation()
            request = RedirectPolicy.redirected(request, to: location, statusCode: statusCode)
        }
        throw URLError(.httpTooManyRedirects)
    }
}
