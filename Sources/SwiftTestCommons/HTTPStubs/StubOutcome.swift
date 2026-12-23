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
/// - ``json(_:statusCode:headers:)``
/// - ``json(encoding:statusCode:headers:encoder:)``
/// - ``text(_:statusCode:headers:)``
/// - ``data(_:contentType:statusCode:headers:)``
/// - ``chunks(_:contentType:statusCode:headers:)``
/// - ``empty(statusCode:headers:)``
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
    /// detect its real type, so name the specific type the server would send. On Linux the chunks
    /// are collected and arrive when the stream finishes.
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
    /// The session follows the redirect with a new request, which is recorded and answered like any
    /// other. That request follows the rules of `URLSession` on Apple platforms, except for cookies:
    ///
    /// - 303 turns every method into `GET`, including `HEAD`. 301 and 302 do so for `POST` only.
    ///   A request that becomes a `GET` loses its body, `Content-Type`, and `Content-Length`.
    ///   307 and 308 keep the method and body.
    /// - `Authorization` and `Proxy-Authorization` set on the request are removed by every redirect,
    ///   even within one origin. `Origin` is removed when the scheme, host, or port changes. All
    ///   other headers stay, including a `Host` you set.
    /// - A `Cookie` header set on the request is also removed when the scheme, host, or port
    ///   changes. This is stricter than `URLSession`, which forwards it, so a passing test does not
    ///   prove that your app withholds the cookie. Remove it in the app's own redirect delegate.
    /// - Headers from the configuration's `httpAdditionalHeaders` are sent with every request to
    ///   every host, so credentials and cookies placed there do reach another origin.
    /// - After 20 redirects, the next one fails the request with `URLError.httpTooManyRedirects`.
    ///
    /// Any other status code, such as 300 or 304, is not followed: the client receives it as a
    /// response with a `Location` header. On Apple platforms a task delegate can observe or refuse
    /// the redirect.
    ///
    /// On Linux the stub follows the redirect itself, by the same rules, because FoundationNetworking
    /// gives custom protocols no redirect support. The session's redirect delegate is never called
    /// there. FoundationNetworking's own HTTP loader forwards every header to every host, including
    /// `Authorization`, `Proxy-Authorization`, and `Cookie`, and also follows 305 and 306, so a test
    /// on Linux cannot show which credentials a real request there sends.
    case redirect(to: URL, statusCode: Int = 302)

    /// Answers with JSON text and a `Content-Type: application/json` header.
    /// - Parameters:
    ///   - json: The UTF-8 JSON text.
    ///   - statusCode: The HTTP status code; defaults to 200.
    ///   - headers: More response header fields. A `Content-Type` here replaces the default one.
    /// - Returns: The outcome.
    public static func json(_ json: String, statusCode: Int = 200, headers: [String: String] = [:]) -> StubOutcome {
        .data(Data(json.utf8), contentType: "application/json", statusCode: statusCode, headers: headers)
    }

    /// Answers with an encoded value and a `Content-Type: application/json` header.
    /// - Parameters:
    ///   - value: The value to encode as the body.
    ///   - statusCode: The HTTP status code; defaults to 200.
    ///   - headers: More response header fields. A `Content-Type` here replaces the default one.
    ///   - encoder: The encoder, including caller-specific date and key strategies.
    /// - Returns: The outcome.
    /// - Throws: Any encoding error.
    public static func json(
        encoding value: some Encodable, statusCode: Int = 200, headers: [String: String] = [:],
        encoder: JSONEncoder = JSONEncoder()
    ) throws -> StubOutcome {
        .data(
            try encoder.encode(value), contentType: "application/json", statusCode: statusCode, headers: headers)
    }

    /// Answers with plain text and a `Content-Type: text/plain` header.
    /// - Parameters:
    ///   - text: The UTF-8 body text.
    ///   - statusCode: The HTTP status code; defaults to 200.
    ///   - headers: More response header fields. A `Content-Type` here replaces the default one.
    /// - Returns: The outcome.
    public static func text(_ text: String, statusCode: Int = 200, headers: [String: String] = [:]) -> StubOutcome {
        .data(Data(text.utf8), contentType: "text/plain", statusCode: statusCode, headers: headers)
    }

    /// Answers with raw bytes, such as an image fixture.
    /// - Parameters:
    ///   - data: The response body bytes.
    ///   - contentType: The value of the `Content-Type` header.
    ///   - statusCode: The HTTP status code; defaults to 200.
    ///   - headers: More response header fields. A `Content-Type` here replaces `contentType`.
    /// - Returns: The outcome.
    public static func data(
        _ data: Data, contentType: String, statusCode: Int = 200, headers: [String: String] = [:]
    ) -> StubOutcome {
        .chunks([data], contentType: contentType, statusCode: statusCode, headers: headers)
    }

    /// Answers with a body that is loaded in pieces; see ``StubResponse`` for how they arrive.
    /// - Parameters:
    ///   - chunks: The pieces of the body, in the order they are loaded.
    ///   - contentType: The value of the `Content-Type` header.
    ///   - statusCode: The HTTP status code; defaults to 200.
    ///   - headers: More response header fields. A `Content-Type` here replaces `contentType`.
    /// - Returns: The outcome.
    public static func chunks(
        _ chunks: [Data], contentType: String, statusCode: Int = 200, headers: [String: String] = [:]
    ) -> StubOutcome {
        // Header names are case-insensitive, so any spelling of the field counts as a replacement.
        let isReplaced = headers.keys.contains { $0.lowercased() == "content-type" }
        let fields = isReplaced ? headers : headers.merging(["Content-Type": contentType]) { given, _ in given }
        return .response(StubResponse(statusCode: statusCode, headers: fields, chunks: chunks))
    }

    /// Answers without a body.
    /// - Parameters:
    ///   - statusCode: The HTTP status code; defaults to 204.
    ///   - headers: The response header fields; none by default.
    /// - Returns: The outcome.
    public static func empty(statusCode: Int = 204, headers: [String: String] = [:]) -> StubOutcome {
        .response(StubResponse(statusCode: statusCode, headers: headers, chunks: []))
    }
}
