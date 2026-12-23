import Foundation

/// How a ``StubbedURLSession`` answers one request: a response, a transport failure, or a redirect.
///
/// The factories build the common responses in place, so a script can mix every kind of outcome:
///
/// ```swift
/// let outcomes: [StubOutcome] = [.failure(URLError(.timedOut)), .text("busy", statusCode: 503), .json("{}")]
/// ```
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Outcomes
/// - ``response(_:)``
/// - ``stream(_:contentType:statusCode:)``
/// - ``failure(_:)``
/// - ``redirect(to:statusCode:)``
///
/// ### Creating common responses
/// - ``json(_:statusCode:)``
/// - ``json(encoding:statusCode:encoder:)``
/// - ``text(_:statusCode:)``
/// - ``data(_:contentType:statusCode:)``
/// - ``chunks(_:contentType:statusCode:)``
/// - ``empty(statusCode:)``
public enum StubOutcome: Sendable {
    /// Answer with an HTTP response.
    case response(StubResponse)
    /// Answer with a body the test supplies while the request is running.
    ///
    /// The response headers arrive at once, then each element of the stream as the test yields
    /// it, so a test can check what a consumer of server-sent events did with one chunk before
    /// sending the next. Finishing the stream completes the request; finishing it with an error
    /// fails the request in the middle of its body. One stream answers one request, so do not
    /// repeat this outcome. `URLSession` holds back the first bytes of a `text/plain` body to
    /// detect its real type, so name the specific type the server would send. On Linux the chunks are collected and arrive when the stream finishes.
    ///
    /// ```swift
    /// let (events, sender) = AsyncThrowingStream<Data, any Error>.makeStream()
    /// let stub = try await StubbedURLSession(outcomes: [.stream(events, contentType: "text/event-stream")])
    /// sender.yield(Data("data: 1\n\n".utf8))
    /// ```
    case stream(AsyncThrowingStream<Data, any Error>, contentType: String, statusCode: Int = 200)
    /// Fail the request before a response arrives, as a transport failure does.
    case failure(URLError)
    /// Redirect to another URL, resolved against the request's own URL when it is relative.
    ///
    /// The session follows the redirect with a new request, which is recorded and answered
    /// like any other. As with a real server, 303 turns the request into a `GET`, 301 and 302 do
    /// so for a `POST`, and other codes keep the method and body. On Apple platforms a task
    /// delegate can observe or refuse the redirect; FoundationNetworking offers custom protocols
    /// no redirect support, so on Linux the stub follows it without consulting the delegate.
    /// A change of scheme, host, or effective port removes the original request's
    /// Authorization, Proxy-Authorization, Cookie, and Host headers.
    case redirect(to: URL, statusCode: Int = 302)

    /// Answers with JSON text; see ``StubResponse/json(_:statusCode:)``.
    /// - Parameters:
    ///   - json: The UTF-8 JSON text.
    ///   - statusCode: The HTTP status code; defaults to 200.
    /// - Returns: The outcome.
    public static func json(_ json: String, statusCode: Int = 200) -> StubOutcome {
        .response(.json(json, statusCode: statusCode))
    }

    /// Answers with an encoded value; see ``StubResponse/json(encoding:statusCode:encoder:)``.
    /// - Parameters:
    ///   - value: The value to encode as the body.
    ///   - statusCode: The HTTP status code; defaults to 200.
    ///   - encoder: The encoder, including caller-specific date and key strategies.
    /// - Returns: The outcome.
    /// - Throws: Any encoding error.
    public static func json(
        encoding value: some Encodable, statusCode: Int = 200, encoder: JSONEncoder = JSONEncoder()
    ) throws -> StubOutcome {
        .response(try .json(encoding: value, statusCode: statusCode, encoder: encoder))
    }

    /// Answers with plain text; see ``StubResponse/text(_:statusCode:)``.
    /// - Parameters:
    ///   - text: The UTF-8 body text.
    ///   - statusCode: The HTTP status code; defaults to 200.
    /// - Returns: The outcome.
    public static func text(_ text: String, statusCode: Int = 200) -> StubOutcome {
        .response(.text(text, statusCode: statusCode))
    }

    /// Answers with raw bytes; see ``StubResponse/data(_:contentType:statusCode:)``.
    /// - Parameters:
    ///   - data: The response body bytes.
    ///   - contentType: The value of the `Content-Type` header.
    ///   - statusCode: The HTTP status code; defaults to 200.
    /// - Returns: The outcome.
    public static func data(_ data: Data, contentType: String, statusCode: Int = 200) -> StubOutcome {
        .response(.data(data, contentType: contentType, statusCode: statusCode))
    }

    /// Answers with a body that arrives in pieces; see ``StubResponse/chunks(_:contentType:statusCode:)``.
    /// - Parameters:
    ///   - chunks: The pieces of the body, in the order they are loaded.
    ///   - contentType: The value of the `Content-Type` header.
    ///   - statusCode: The HTTP status code; defaults to 200.
    /// - Returns: The outcome.
    public static func chunks(_ chunks: [Data], contentType: String, statusCode: Int = 200) -> StubOutcome {
        .response(.chunks(chunks, contentType: contentType, statusCode: statusCode))
    }

    /// Answers without a body; see ``StubResponse/empty(statusCode:)``.
    /// - Parameter statusCode: The HTTP status code; defaults to 204.
    /// - Returns: The outcome.
    public static func empty(statusCode: Int = 204) -> StubOutcome {
        .response(.empty(statusCode: statusCode))
    }
}
