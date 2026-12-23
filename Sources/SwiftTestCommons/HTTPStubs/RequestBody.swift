import Foundation

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

enum RequestBody {
    /// Copies a request, moving a streamed body into `httpBody` so it can be inspected.
    static func recordable(_ request: URLRequest) throws(URLError) -> URLRequest {
        var copy = request
        if copy.httpBody == nil, let stream = copy.httpBodyStream {
            copy.httpBodyStream = nil
            copy.httpBody = try read(stream)
        }
        return copy
    }

    /// Reads a stream to its end, failing instead of returning a truncated body.
    static func read(_ stream: InputStream) throws(URLError) -> Data {
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while true {
            let count = stream.read(&buffer, maxLength: buffer.count)
            if count == 0 { return data }
            guard count > 0 else {
                let cause = stream.streamError.map { [NSUnderlyingErrorKey: $0] } ?? [:]
                throw URLError(.requestBodyStreamExhausted, userInfo: cause)
            }
            data.append(buffer, count: count)
        }
    }
}
