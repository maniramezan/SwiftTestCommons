import Foundation
import Testing

@testable import SwiftTestCommons

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

struct RequestBodyTests {
    private let url: URL

    init() throws {
        url = try #require(URL(string: "https://example.test/items?page=1"))
    }

    @Test func `a streamed body is recorded as data`() throws {
        var request = URLRequest(url: url)
        request.httpBodyStream = InputStream(data: Data("streamed".utf8))
        #expect(try RequestBody.recordable(request).httpBody == Data("streamed".utf8))
        #expect(try RequestBody.read(InputStream(data: Data())).isEmpty)
    }

    @Test func `a body stream that cannot be read throws instead of returning partial data`() throws {
        try withTemporaryDirectory { directory in
            let missing = directory.url.appendingPathComponent("missing").path
            let stream = try #require(InputStream(fileAtPath: missing))
            let error = #expect(throws: URLError.self) { try RequestBody.read(stream) }
            #expect(error?.code == .requestBodyStreamExhausted)
        }
    }
}
