import Foundation

/// A canned HTTP response returned by a ``StubbedURLSession``.
///
/// The body is a list of chunks. Most responses hold one; use ``chunks(_:contentType:statusCode:)``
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
/// ### Creating common responses
/// - ``json(_:statusCode:)``
/// - ``json(encoding:statusCode:encoder:)``
/// - ``text(_:statusCode:)``
/// - ``data(_:contentType:statusCode:)``
/// - ``chunks(_:contentType:statusCode:)``
/// - ``empty(statusCode:)``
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

    /// Creates a JSON response with a `Content-Type: application/json` header.
    /// - Parameters:
    ///   - json: The UTF-8 JSON text.
    ///   - statusCode: The HTTP status code; defaults to 200.
    /// - Returns: The response.
    public static func json(_ json: String, statusCode: Int = 200) -> StubResponse {
        .data(Data(json.utf8), contentType: "application/json", statusCode: statusCode)
    }

    /// Creates a JSON response by encoding a value, with a `Content-Type: application/json` header.
    /// - Parameters:
    ///   - value: The value to encode as the body.
    ///   - statusCode: The HTTP status code; defaults to 200.
    ///   - encoder: The encoder, including caller-specific date and key strategies.
    /// - Returns: The response.
    /// - Throws: Any encoding error.
    public static func json(
        encoding value: some Encodable, statusCode: Int = 200, encoder: JSONEncoder = JSONEncoder()
    ) throws -> StubResponse {
        .data(try encoder.encode(value), contentType: "application/json", statusCode: statusCode)
    }

    /// Creates a plain-text response with a `Content-Type: text/plain` header.
    /// - Parameters:
    ///   - text: The UTF-8 body text.
    ///   - statusCode: The HTTP status code; defaults to 200.
    /// - Returns: The response.
    public static func text(_ text: String, statusCode: Int = 200) -> StubResponse {
        .data(Data(text.utf8), contentType: "text/plain", statusCode: statusCode)
    }

    /// Creates a response from raw bytes, such as an image fixture.
    /// - Parameters:
    ///   - data: The response body bytes.
    ///   - contentType: The value of the `Content-Type` header.
    ///   - statusCode: The HTTP status code; defaults to 200.
    /// - Returns: The response.
    public static func data(_ data: Data, contentType: String, statusCode: Int = 200) -> StubResponse {
        StubResponse(statusCode: statusCode, headers: ["Content-Type": contentType], body: data)
    }

    /// Creates a response whose body is loaded in pieces.
    /// - Parameters:
    ///   - chunks: The pieces of the body, in the order they are loaded.
    ///   - contentType: The value of the `Content-Type` header.
    ///   - statusCode: The HTTP status code; defaults to 200.
    /// - Returns: The response.
    public static func chunks(_ chunks: [Data], contentType: String, statusCode: Int = 200) -> StubResponse {
        StubResponse(statusCode: statusCode, headers: ["Content-Type": contentType], chunks: chunks)
    }

    /// Creates a response without a body or headers.
    /// - Parameter statusCode: The HTTP status code; defaults to 204.
    /// - Returns: The response.
    public static func empty(statusCode: Int = 204) -> StubResponse {
        StubResponse(statusCode: statusCode, chunks: [])
    }
}
