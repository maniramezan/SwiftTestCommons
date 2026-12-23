import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// Runs a test against a session that answers successive requests with `outcomes`.
///
/// The stub is released when `body` returns or throws, and its route is reusable afterward.
///
/// ```swift
/// try await withStubbedURLSession(outcomes: [.json("[]")]) { stub in
///     let client = APIClient(session: stub.session)
///     _ = try await client.items()
/// }
/// ```
///
/// Available on every platform the package supports, including Linux.
/// - Parameters:
///   - outcomes: Responses, failures, and redirects for successive requests.
///   - exhaustion: The behavior after the last outcome; defaults to failing with ``ScriptExhausted``.
///   - configuration: The base configuration; it is copied, not modified.
///   - isolation: The caller's actor; leave the default.
///   - body: Uses the stub, in the caller's isolation.
/// - Returns: The value `body` returns.
/// - Throws: ``StubbedURLSession/PoolExhausted``, cancellation, or an error thrown by `body`.
public func withStubbedURLSession<Output>(
    outcomes: [StubOutcome],
    exhaustion: ExhaustionPolicy<StubOutcome> = .fail,
    configuration: URLSessionConfiguration = .ephemeral,
    isolation: isolated (any Actor)? = #isolation,
    _ body: (StubbedURLSession) async throws -> Output
) async throws -> Output {
    let stub = try await StubbedURLSession(
        outcomes: outcomes, exhaustion: exhaustion, configuration: configuration)
    return try await releasing(stub, isolation: isolation, after: body)
}

/// Runs a test against a session that answers each request with the first route it matches.
///
/// The stub is released when `body` returns or throws, and its route is reusable afterward.
///
/// Available on every platform the package supports, including Linux.
/// - Parameters:
///   - routes: The routes to try in order.
///   - unmatched: The outcome for requests no route matches; `nil` fails them and adds them to
///     ``StubbedURLSession/unexpectedRequests``.
///   - configuration: The base configuration; it is copied, not modified.
///   - isolation: The caller's actor; leave the default.
///   - body: Uses the stub, in the caller's isolation.
/// - Returns: The value `body` returns.
/// - Throws: ``StubbedURLSession/PoolExhausted``, cancellation, or an error thrown by `body`.
public func withStubbedURLSession<Output>(
    routes: [StubRoute],
    unmatched: StubOutcome? = nil,
    configuration: URLSessionConfiguration = .ephemeral,
    isolation: isolated (any Actor)? = #isolation,
    _ body: (StubbedURLSession) async throws -> Output
) async throws -> Output {
    let stub = try await StubbedURLSession(routes: routes, unmatched: unmatched, configuration: configuration)
    return try await releasing(stub, isolation: isolation, after: body)
}

/// Runs a test against a session that answers each request with `handler`.
///
/// The stub is released when `body` returns or throws, and its route is reusable afterward.
///
/// Available on every platform the package supports, including Linux.
/// - Parameters:
///   - configuration: The base configuration; it is copied, not modified.
///   - handler: Returns the outcome for a request, or throws to fail it.
///   - isolation: The caller's actor; leave the default.
///   - body: Uses the stub, in the caller's isolation.
/// - Returns: The value `body` returns.
/// - Throws: ``StubbedURLSession/PoolExhausted``, cancellation, or an error thrown by `body`.
public func withStubbedURLSession<Output>(
    configuration: URLSessionConfiguration = .ephemeral,
    handler: @escaping @Sendable (URLRequest) async throws -> StubOutcome,
    isolation: isolated (any Actor)? = #isolation,
    _ body: (StubbedURLSession) async throws -> Output
) async throws -> Output {
    let stub = try await StubbedURLSession(configuration: configuration, handler: handler)
    return try await releasing(stub, isolation: isolation, after: body)
}

private func releasing<Output>(
    _ stub: StubbedURLSession, isolation: isolated (any Actor)?, after body: (StubbedURLSession) async throws -> Output
) async throws -> Output {
    let output: Output
    do {
        output = try await body(stub)
    } catch {
        await stub.release()
        throw error
    }
    await stub.release()
    return output
}
