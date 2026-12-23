import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// A `URLSession` whose requests are answered in process and never reach the network.
///
/// Answer requests from a script, by path, or with a handler:
///
/// ```swift
/// let stub = try await StubbedURLSession(outcomes: [.failure(URLError(.timedOut)), .json(#"{"id":1}"#)])
/// let client = APIClient(session: stub.session)
/// ```
///
/// Inject ``session`` into the code under test, then inspect ``requests`` and assert that
/// ``unexpectedRequests`` is empty. Each instance routes only its own requests, so parallel
/// tests stub independently. Prefer ``withStubbedURLSession(outcomes:exhaustion:configuration:isolation:_:)``
/// and its siblings, which end the stub for you.
///
/// ### Lifetime
///
/// Up to ``maximumConcurrentSessions`` stubs can be alive at once; creating another waits for a
/// route to become free. End a stub with ``release()``, or with ``invalidate()`` where the test
/// cannot await. Deinitialization also invalidates it, so keep the stub alive while its session
/// is in use. A route is reused only after its session finished invalidating, so outstanding
/// requests cannot reach a replacement stub.
///
/// ### Sessions you create yourself
///
/// When the code under test builds its own `URLSession`, or the test needs a session delegate for
/// metrics or redirects, create that session from ``configuration``. Its requests are routed and
/// recorded here too. Invalidate it before ending the stub: the stub cannot do so for you.
///
/// Available on every platform the package supports, including Linux. FoundationNetworking passes
/// custom protocols only the request itself, so on Linux the configuration's
/// `httpAdditionalHeaders` and bodies given to `upload(for:from:)` are not recorded. Set headers
/// and `httpBody` on the request for portable tests.
///
/// ## Topics
///
/// ### Creating a session
/// - ``init(outcomes:exhaustion:configuration:waitingForRouteUpTo:)``
/// - ``init(routes:unmatched:configuration:waitingForRouteUpTo:)``
/// - ``init(configuration:waitingForRouteUpTo:handler:)``
/// - ``StubOutcome``
/// - ``StubRoute``
/// - ``maximumConcurrentSessions``
/// - ``PoolExhausted``
///
/// ### Using the session
/// - ``session``
/// - ``configuration``
///
/// ### Inspecting requests
/// - ``requests``
/// - ``requestCount``
/// - ``lastRequest``
/// - ``decodedBodies(as:decoder:)``
/// - ``waitForRequests(_:timeout:)``
/// - ``reset()``
///
/// ### Detecting unexpected requests
/// - ``unexpectedRequests``
/// - ``UnmatchedRequest``
///
/// ### Ending the session
/// - ``release()``
/// - ``invalidate()``
public final class StubbedURLSession: Sendable {
    /// No route became free in time because ``maximumConcurrentSessions`` stubs are alive.
    ///
    /// End stubs when each test finishes so their routes can be reused.
    public struct PoolExhausted: Error, Hashable {}

    /// A request matched none of the stub's routes, and the stub has no `unmatched` outcome.
    ///
    /// ## Topics
    ///
    /// ### Reading the failure
    /// - ``method``
    /// - ``path``
    public struct UnmatchedRequest: Error, Hashable {
        /// The request's HTTP method.
        public let method: String
        /// The request's URL path.
        public let path: String

        init(_ request: URLRequest) {
            method = request.httpMethod ?? "GET"
            path = request.url?.path ?? ""
        }
    }

    /// The number of stubbed sessions that can route requests at the same time.
    public static var maximumConcurrentSessions: Int { StubURLProtocol.pool.count }

    /// The session to inject into the code under test.
    public let session: URLSession
    private let traffic: StubTraffic
    private let released: AsyncGate

    /// Frees the route once the session can deliver no more requests.
    private final class SessionDelegate: NSObject, URLSessionDelegate {
        private let slot: Int
        private let owner: UUID
        private let released: AsyncGate

        init(slot: Int, owner: UUID, released: AsyncGate) {
            self.slot = slot
            self.owner = owner
            self.released = released
        }

        func urlSession(_ session: URLSession, didBecomeInvalidWithError error: (any Error)?) {
            StubURLProtocol.release(slot, owner: owner)
            released.open()
        }
    }

    /// Creates a session that answers successive requests with `outcomes` in order.
    ///
    /// A request the script and its policy cannot answer fails and is added to ``unexpectedRequests``.
    /// - Parameters:
    ///   - outcomes: Responses, failures, and redirects for successive requests.
    ///   - exhaustion: The behavior after the last outcome; defaults to failing with ``ScriptExhausted``.
    ///   - configuration: The base configuration; it is copied, not modified.
    ///   - timeout: The real-time budget for a route to become free.
    /// - Throws: ``PoolExhausted`` when no route frees up in time, or cancellation.
    /// - Precondition: `timeout` is not negative.
    public convenience init(
        outcomes: [StubOutcome],
        exhaustion: ExhaustionPolicy<StubOutcome> = .fail,
        configuration: URLSessionConfiguration = .ephemeral,
        waitingForRouteUpTo timeout: Duration = .seconds(10)
    ) async throws {
        try await self.init(
            .script(ScriptedValues(outcomes, exhaustion: exhaustion)), configuration: configuration,
            waitingForRouteUpTo: timeout)
    }

    /// Creates a session that answers each request with the first route it matches.
    /// - Parameters:
    ///   - routes: The routes to try in order.
    ///   - unmatched: The outcome for requests no route matches; `nil` fails them with
    ///     ``UnmatchedRequest`` and adds them to ``unexpectedRequests``.
    ///   - configuration: The base configuration; it is copied, not modified.
    ///   - timeout: The real-time budget for a route to become free.
    /// - Throws: ``PoolExhausted`` when no route frees up in time, or cancellation.
    /// - Precondition: `timeout` is not negative.
    public convenience init(
        routes: [StubRoute],
        unmatched: StubOutcome? = nil,
        configuration: URLSessionConfiguration = .ephemeral,
        waitingForRouteUpTo timeout: Duration = .seconds(10)
    ) async throws {
        try await self.init(
            .routes(routes, unmatched: unmatched), configuration: configuration, waitingForRouteUpTo: timeout)
    }

    /// Creates a session that answers each request with `handler`.
    ///
    /// The handler runs in a task per request, and cancelling the request cancels it. Await an
    /// ``AsyncGate`` to hold a request in flight, or sleep on a ``ManualClock`` to add latency.
    /// - Parameters:
    ///   - configuration: The base configuration; it is copied, not modified.
    ///   - timeout: The real-time budget for a route to become free.
    ///   - handler: Returns the outcome for a request, or throws to fail it.
    /// - Throws: ``PoolExhausted`` when no route frees up in time, or cancellation.
    /// - Precondition: `timeout` is not negative.
    public convenience init(
        configuration: URLSessionConfiguration = .ephemeral,
        waitingForRouteUpTo timeout: Duration = .seconds(10),
        handler: @escaping @Sendable (URLRequest) async throws -> StubOutcome
    ) async throws {
        try await self.init(.handler(handler), configuration: configuration, waitingForRouteUpTo: timeout)
    }

    init(
        _ source: StubTraffic.Source, configuration: URLSessionConfiguration, waitingForRouteUpTo timeout: Duration
    ) async throws {
        guard let configuration = configuration.copy() as? URLSessionConfiguration else {
            preconditionFailure("URLSessionConfiguration.copy() returned another type")
        }
        let traffic = StubTraffic(source)
        let owner = UUID()
        guard
            let slot = try await StubURLProtocol.acquire(
                owner: owner, { try await traffic.answer($0) }, waitingUpTo: timeout)
        else {
            throw PoolExhausted()
        }
        configuration.protocolClasses = [StubURLProtocol.pool[slot]]
        let released = AsyncGate()
        self.traffic = traffic
        self.released = released
        session = URLSession(
            configuration: configuration,
            delegate: SessionDelegate(slot: slot, owner: owner, released: released), delegateQueue: nil)
    }

    deinit { invalidate() }

    /// A configuration that routes requests to this stub, for code that creates its own session.
    ///
    /// Invalidate sessions created from it before ending the stub. Their requests fail once the
    /// route is released, and could reach another stub that has since claimed the same route.
    public var configuration: URLSessionConfiguration { session.configuration }

    /// The requests received so far in arrival order, including redirected and unexpected ones.
    public var requests: [URLRequest] { traffic.requests }

    /// The number of requests received so far.
    public var requestCount: Int { traffic.requests.count }

    /// The most recent request, or `nil` before the first one.
    public var lastRequest: URLRequest? { traffic.requests.last }

    /// The requests the script or routes could not answer, in arrival order.
    ///
    /// `URLSession` may wrap or replace the error such a request fails with, and code under test
    /// may handle it, so assert that this is empty instead of relying on the error.
    /// Requests answered by an exhaustion policy, an `unmatched` outcome, or a handler are expected.
    public var unexpectedRequests: [URLRequest] { traffic.unexpectedRequests }

    /// Decodes the JSON bodies of the recorded requests in arrival order.
    /// - Parameters:
    ///   - type: The type every body decodes to.
    ///   - decoder: The decoder, including caller-specific date and key strategies.
    /// - Returns: The decoded bodies; requests without a body are skipped.
    /// - Throws: Any decoding error.
    public func decodedBodies<Body: Decodable>(
        as type: Body.Type, decoder: JSONDecoder = JSONDecoder()
    ) throws -> [Body] {
        try requests.compactMap(\.httpBody).map { try decoder.decode(type, from: $0) }
    }

    /// Clears the recorded and unexpected requests. A script continues where it was.
    ///
    /// Pending ``waitForRequests(_:timeout:)`` calls observe the new history.
    public func reset() {
        traffic.reset()
    }

    /// Waits in real time until at least `count` requests have arrived.
    ///
    /// Requests are recorded before they are answered, so a request held in the handler counts.
    /// Wakes when a request arrives rather than polling.
    /// - Parameters:
    ///   - count: The nonnegative minimum number of requests.
    ///   - timeout: The real-time observation budget.
    /// - Returns: A snapshot containing at least `count` requests.
    /// - Throws: ``ObservationTimeout`` with the last snapshot, or cancellation.
    /// - Precondition: `count` and `timeout` are not negative.
    @discardableResult
    public func waitForRequests(_ count: Int, timeout: Duration = .seconds(2)) async throws -> [URLRequest] {
        precondition(count >= 0, "A request count cannot be negative")
        return try await traffic.waitForRequests(count, timeout: timeout)
    }

    /// Cancels outstanding tasks in ``session`` and stops routing requests to the stub.
    ///
    /// Returns at once; the route becomes reusable when the session finishes invalidating. Prefer
    /// ``release()`` where the test can await. Repeated calls are harmless.
    public func invalidate() {
        session.invalidateAndCancel()
    }

    /// Invalidates the session and waits until its route can be reused.
    ///
    /// Returns early when the calling task is cancelled; the route is still released in the
    /// background. Repeated calls are harmless.
    public func release() async {
        invalidate()
        // The wait throws only on cancellation, which does not undo the invalidation.
        try? await released.wait()
    }
}
