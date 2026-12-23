import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

enum RedirectPolicy {
    /// The request that follows a redirect, with the method and body HTTP clients use.
    static func redirected(_ request: URLRequest, to location: URL, statusCode: Int) -> URLRequest {
        let url = URL(string: location.relativeString, relativeTo: location.baseURL ?? request.url) ?? location
        var next = request
        next.url = url.absoluteURL
        if !sameOrigin(request.url, next.url) {
            for field in ["Authorization", "Proxy-Authorization", "Cookie", "Host"] {
                next.setValue(nil, forHTTPHeaderField: field)
            }
        }
        let method = request.httpMethod ?? "GET"
        if (statusCode == 303 && method != "HEAD") || ([301, 302].contains(statusCode) && method == "POST") {
            next.httpMethod = "GET"
            next.httpBody = nil
            next.setValue(nil, forHTTPHeaderField: "Content-Length")
            next.setValue(nil, forHTTPHeaderField: "Content-Type")
        }
        return next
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
