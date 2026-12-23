import Foundation

/// A canned HTTP response returned by a ``StubbedURLSession``.
///
/// Scripts and routes usually need only the factories on ``StubOutcome``, such as
/// ``StubOutcome/json(_:statusCode:headers:)``. Create a response for full control of its headers.
///
/// The body is a list of chunks. Most responses hold one; use ``init(statusCode:headers:chunks:)``
/// to load a body in pieces. `URLSession` may join pieces that arrive close together, so when a
/// test must observe each piece, send them with ``StubOutcome/stream(_:contentType:statusCode:)``.
///
/// Available on every platform the package supports, including Linux. FoundationNetworking keeps
/// only the last chunk a custom protocol loads, so on Linux the chunks arrive joined.
///
/// ## Topics
///
/// ### Creating a response
/// - ``init(statusCode:headers:body:)``
/// - ``init(statusCode:headers:chunks:)``
///
/// ### Response contents
/// - ``statusCode``
/// - ``headers``
/// - ``body``
/// - ``chunks``
public struct StubResponse: Sendable, Hashable {
    /// The HTTP status code.
    public var statusCode: Int
    /// The response header fields.
    public var headers: [String: String]
    /// The pieces of the body, in the order they are loaded. Empty chunks are skipped.
    public var chunks: [Data]

    /// The complete response body. Setting it replaces every chunk with one.
    public var body: Data {
        get { Data(chunks.joined()) }
        set { chunks = [newValue] }
    }

    /// Creates a response whose body arrives at once.
    /// - Parameters:
    ///   - statusCode: The HTTP status code; defaults to 200.
    ///   - headers: The response header fields.
    ///   - body: The response body bytes.
    public init(statusCode: Int = 200, headers: [String: String] = [:], body: Data = Data()) {
        self.init(statusCode: statusCode, headers: headers, chunks: [body])
    }

    /// Creates a response whose body arrives in pieces.
    /// - Parameters:
    ///   - statusCode: The HTTP status code; defaults to 200.
    ///   - headers: The response header fields.
    ///   - chunks: The pieces of the body, in the order they are loaded.
    public init(statusCode: Int = 200, headers: [String: String] = [:], chunks: [Data]) {
        self.statusCode = statusCode
        self.headers = headers
        self.chunks = chunks
    }
}
