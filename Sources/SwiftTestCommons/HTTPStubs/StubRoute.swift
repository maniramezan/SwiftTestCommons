import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// An outcome for requests with a given path and, optionally, method.
///
/// Pass routes to a ``StubbedURLSession`` when requests arrive in an order the test does not
/// control. The first matching route answers, and it answers every request it matches.
///
/// ```swift
/// let routes = [
///     StubRoute("GET", "/items", .json("[]")),
///     StubRoute("/health", .empty()),
/// ]
/// ```
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Creating a route
/// - ``init(_:_:)``
/// - ``init(_:_:_:)``
///
/// ### Route contents
/// - ``method``
/// - ``path``
/// - ``outcome``
///
/// ### Matching
/// - ``matches(_:)``
public struct StubRoute: Sendable {
    /// The HTTP method to match without regard to case, or `nil` to match any method.
    public let method: String?
    /// The URL path to match exactly, percent-decoded and without the query.
    ///
    /// A trailing slash counts: `/items` and `/items/` are different paths.
    public let path: String
    /// The answer for matching requests.
    public let outcome: StubOutcome

    /// Creates a route that matches any method.
    /// - Parameters:
    ///   - path: The URL path to match exactly, such as `/items/1`.
    ///   - outcome: The answer for matching requests.
    public init(_ path: String, _ outcome: StubOutcome) {
        method = nil
        self.path = path
        self.outcome = outcome
    }

    /// Creates a route that matches one method.
    /// - Parameters:
    ///   - method: The HTTP method to match without regard to case, such as `POST`.
    ///   - path: The URL path to match exactly, such as `/items/1`.
    ///   - outcome: The answer for matching requests.
    public init(_ method: String, _ path: String, _ outcome: StubOutcome) {
        self.method = method
        self.path = path
        self.outcome = outcome
    }

    /// Whether this route answers a request.
    ///
    /// The host and query are ignored; use a handler to choose by either. A URL without a path
    /// matches `/`.
    /// - Parameter request: The request to compare.
    /// - Returns: Whether the method and path match.
    public func matches(_ request: URLRequest) -> Bool {
        if let method, method.uppercased() != (request.httpMethod ?? "GET").uppercased() {
            return false
        }
        return request.stubPath == path
    }
}

extension URLRequest {
    /// The percent-decoded path that routes compare: `/` when the URL has none, and with any trailing slash.
    var stubPath: String {
        // `URL.path` would drop a trailing slash.
        let path = url?.absoluteURL.path(percentEncoded: false) ?? ""
        return path.isEmpty ? "/" : path
    }
}
