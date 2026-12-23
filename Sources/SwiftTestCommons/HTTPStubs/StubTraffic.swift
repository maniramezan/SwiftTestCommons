import Foundation
import Synchronization

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// Records the requests of one stubbed session and chooses their outcomes.
///
/// Recording a request and claiming its scripted outcome are one atomic step, so request *n*
/// always receives outcome *n* even when requests arrive concurrently.
final class StubTraffic: Sendable {
    typealias Handler = @Sendable (URLRequest) async throws -> StubOutcome

    /// Where outcomes come from.
    enum Source: Sendable {
        case handler(Handler)
        case script(ScriptedValues<StubOutcome>)
        case routes([StubRoute], unmatched: StubOutcome?)
    }

    private struct State {
        var source: Source
        var requests: [URLRequest] = []
        var unexpectedRequests: [URLRequest] = []

        /// Records a request and claims its outcome, or returns the handler that computes it.
        mutating func receive(_ request: URLRequest) throws -> Handler {
            let index = requests.count
            requests.append(request)
            do {
                switch source {
                case .handler(let handler):
                    return handler
                case .script(var script):
                    defer { source = .script(script) }
                    let outcome = try script.next(callIndex: index)
                    return { _ in outcome }
                case .routes(let routes, let unmatched):
                    let route = routes.first { $0.matches(request) }
                    guard let outcome = route?.outcome ?? unmatched else {
                        throw StubbedURLSession.UnmatchedRequest(request)
                    }
                    return { _ in outcome }
                }
            } catch {
                unexpectedRequests.append(request)
                throw error
            }
        }
    }

    private let state: Mutex<State>
    private let changes = ChangeSignal()

    init(_ source: Source) {
        state = Mutex(State(source: source))
    }

    var requests: [URLRequest] { state.withLock { $0.requests } }

    var unexpectedRequests: [URLRequest] { state.withLock { $0.unexpectedRequests } }

    /// Records `request`, wakes observers, then produces its outcome.
    func answer(_ request: URLRequest) async throws -> StubOutcome {
        let received = Result { try state.withLock { try $0.receive(request) } }
        changes.notify()
        return try await received.get()(request)
    }

    func reset() {
        state.withLock { state in
            state.requests.removeAll()
            state.unexpectedRequests.removeAll()
        }
        changes.notify()
    }

    func waitForRequests(_ count: Int, timeout: Duration) async throws -> [URLRequest] {
        try await changes.observe(
            timeout: timeout, operation: { self.requests }, matching: { $0.count >= count })
    }
}
