import Synchronization

/// A scripted fake that records each request and answers with the next scripted outcome.
///
/// Use it to implement an injected dependency: forward each call to ``respond(to:)``.
/// Requests are numbered from zero in arrival order. Each request claims the next outcome
/// when it arrives, even when an earlier request is held and finishes later.
/// ``hold(requestAt:)`` returns a gate that suspends a specific request after it is recorded
/// and before it is answered, so a test can observe in-flight state deterministically.
///
/// ```swift
/// let responder = ScriptedResponder<String, Int>([.success(1), .failure(TestError())])
/// let fetch: @Sendable (String) async throws -> Int = { try await responder.respond(to: $0) }
/// ```
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Creating a responder
/// - ``init(_:exhaustion:)``
/// - ``init(responses:exhaustion:)``
/// - ``append(_:)``
/// - ``ExhaustionPolicy``
///
/// ### Answering requests
/// - ``respond(to:)``
/// - ``hold(requestAt:)``
/// - ``ScriptExhausted``
///
/// ### Inspecting requests
/// - ``requests``
/// - ``requestCount``
/// - ``lastRequest``
/// - ``waitForRequests(_:timeout:)``
/// - ``reset()``
public final class ScriptedResponder<Request: Sendable, Response: Sendable>: Sendable {
    private struct State {
        var script: ScriptedValues<Result<Response, any Error>>
        var requests: [Request] = []
        var gates: [Int: AsyncGate] = [:]
    }

    /// What a request received when it arrived.
    private struct Arrival {
        let index: Int
        let gate: AsyncGate?
        let outcome: Result<Response, any Error>?
    }

    private let state: Mutex<State>
    private let changes = ChangeSignal()

    /// Creates a responder that answers requests with `outcomes` in order.
    /// - Parameters:
    ///   - outcomes: Successes and failures for successive requests.
    ///   - exhaustion: The behavior after the last outcome; defaults to throwing ``ScriptExhausted``.
    public init(
        _ outcomes: [Result<Response, any Error>],
        exhaustion: ExhaustionPolicy<Result<Response, any Error>> = .fail
    ) {
        state = Mutex(State(script: ScriptedValues(outcomes, exhaustion: exhaustion)))
    }

    /// Creates a responder whose scripted outcomes all succeed.
    /// - Parameters:
    ///   - responses: Responses for successive requests.
    ///   - exhaustion: The behavior after the last response; defaults to throwing ``ScriptExhausted``.
    public convenience init(
        responses: [Response], exhaustion: ExhaustionPolicy<Result<Response, any Error>> = .fail
    ) {
        self.init(responses.map { .success($0) }, exhaustion: exhaustion)
    }

    /// The recorded requests in arrival order, including requests still held or in flight.
    public var requests: [Request] { state.withLock { $0.requests } }

    /// The number of recorded requests.
    public var requestCount: Int { state.withLock { $0.requests.count } }

    /// The most recent request, or `nil` before the first one.
    public var lastRequest: Request? { state.withLock { $0.requests.last } }

    /// Adds an outcome to the end of the script.
    ///
    /// When the script has already run out, the outcome answers the next request to arrive,
    /// or a held request that arrived without an outcome, whichever is answered first.
    /// - Parameter outcome: The success or failure to script.
    public func append(_ outcome: Result<Response, any Error>) {
        state.withLock { $0.script.append(outcome) }
    }

    /// Returns a gate that holds the request with the given zero-based index until opened.
    ///
    /// Register the hold before the request arrives. The request is recorded before it waits,
    /// and cancelling the calling task while held throws `CancellationError`. Repeated calls
    /// with one index return the same gate.
    /// - Parameter index: The zero-based index of the request to hold.
    /// - Returns: The gate to open when the request may proceed.
    /// - Precondition: `index` is not negative.
    public func hold(requestAt index: Int) -> AsyncGate {
        precondition(index >= 0, "A request index cannot be negative")
        return state.withLock { state in
            if let gate = state.gates[index] { return gate }
            let gate = AsyncGate()
            state.gates[index] = gate
            return gate
        }
    }

    /// Records `request` and answers it with the next scripted outcome.
    /// - Parameter request: The request made to the faked dependency.
    /// - Returns: The scripted response.
    /// - Throws: A scripted failure, ``ScriptExhausted``, or cancellation while held.
    public func respond(to request: Request) async throws -> Response {
        let arrival = state.withLock { state in
            let index = state.requests.count
            state.requests.append(request)
            return Arrival(index: index, gate: state.gates[index], outcome: state.script.takeScripted())
        }
        changes.notify()
        if let gate = arrival.gate {
            try await gate.wait()
        }
        if let outcome = arrival.outcome {
            return try outcome.get()
        }
        return try state.withLock { try $0.script.next(callIndex: arrival.index) }.get()
    }

    /// Clears the recorded requests and restarts request numbering at zero.
    ///
    /// The script continues where it was. Registered holds are forgotten; a request already
    /// suspended by one stays suspended until its gate opens. Pending
    /// ``waitForRequests(_:timeout:)`` calls observe the new history.
    public func reset() {
        state.withLock { state in
            state.requests.removeAll()
            state.gates.removeAll()
        }
        changes.notify()
    }

    /// Waits in real time until at least `count` requests have been recorded.
    ///
    /// Wakes when a request arrives rather than polling.
    /// - Parameters:
    ///   - count: The nonnegative minimum number of requests.
    ///   - timeout: The real-time observation budget.
    /// - Returns: A snapshot containing at least `count` requests.
    /// - Throws: ``ObservationTimeout`` with the last snapshot, or cancellation.
    /// - Precondition: `count` and `timeout` are not negative.
    @discardableResult
    public func waitForRequests(_ count: Int, timeout: Duration = .seconds(2)) async throws -> [Request] {
        precondition(count >= 0, "A request count cannot be negative")
        return try await changes.observe(
            timeout: timeout, operation: { self.requests }, matching: { $0.count >= count })
    }
}
