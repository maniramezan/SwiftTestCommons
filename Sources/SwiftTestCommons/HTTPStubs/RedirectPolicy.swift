import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

/// How the stub turns a redirect into the next request.
///
/// The rules are those of `URLSession` on Apple platforms, as observed against a real server, with
/// one deliberate exception: a `Cookie` header set on the request does not reach another origin,
/// although `URLSession` would forward it.
enum RedirectPolicy {
    /// Headers that no redirect carries over, even within one origin.
    static let fieldsRemovedAlways = ["Authorization", "Proxy-Authorization"]
    /// Headers that a redirect to another scheme, host, or port does not carry over.
    ///
    /// `URLSession` removes `Origin` but keeps `Cookie`; removing both is stricter.
    static let fieldsRemovedAcrossOrigins = ["Cookie", "Origin"]
    /// Headers that describe a body, removed when the next request has none.
    static let fieldsRemovedWithBody = ["Content-Length", "Content-Type"]

    /// The number of redirects followed for one request before it fails.
    static let maxRedirects = 20

    /// Whether clients follow a response with this status code; they deliver any other as it is.
    static func isFollowed(statusCode: Int) -> Bool {
        [301, 302, 303, 307, 308].contains(statusCode)
    }

    /// The request that follows a redirect.
    ///
    /// Headers from the session's `httpAdditionalHeaders` need no care here: the URL loading
    /// system adds them to the returned request again.
    static func redirected(_ request: URLRequest, to location: URL, statusCode: Int) -> URLRequest {
        var next = request
        next.url = destination(of: location, from: request.url)
        var removed = fieldsRemovedAlways
        if !sameOrigin(request.url, next.url) {
            removed += fieldsRemovedAcrossOrigins
        }
        let isPost = request.httpMethod?.uppercased() == "POST"
        if statusCode == 303 || ([301, 302].contains(statusCode) && isPost) {
            next.httpMethod = "GET"
            next.httpBody = nil
            removed += fieldsRemovedWithBody
        }
        for field in removed {
            next.setValue(nil, forHTTPHeaderField: field)
        }
        return next
    }

    /// Resolves a location against the request's URL, keeping the request's fragment when the
    /// location has none.
    private static func destination(of location: URL, from source: URL?) -> URL {
        let resolved = URL(string: location.absoluteString, relativeTo: source)?.absoluteURL ?? location
        guard resolved.fragment == nil, let source,
            let fragment = URLComponents(url: source, resolvingAgainstBaseURL: true)?.percentEncodedFragment,
            var components = URLComponents(url: resolved, resolvingAgainstBaseURL: true)
        else {
            return resolved
        }
        components.percentEncodedFragment = fragment
        return components.url ?? resolved
    }

    private static func sameOrigin(_ source: URL?, _ destination: URL?) -> Bool {
        guard let source, let destination, let scheme = source.scheme?.lowercased(),
            scheme == destination.scheme?.lowercased(), let host = source.host?.lowercased(),
            host == destination.host?.lowercased()
        else { return false }
        let defaultPort = scheme == "https" ? 443 : (scheme == "http" ? 80 : nil)
        return (source.port ?? defaultPort) == (destination.port ?? defaultPort)
    }
}
