import Foundation
import Testing
import SwiftTestCommons

struct StubResponseTests {
    @Test func `reading the body joins the chunks and setting it replaces them`() {
        var response = StubResponse(chunks: [Data("a".utf8), Data("b".utf8)])
        #expect(response.statusCode == 200)
        #expect(response.headers.isEmpty)
        #expect(response.body == Data("ab".utf8))
        response.body = Data("c".utf8)
        #expect(response.chunks == [Data("c".utf8)])
        #expect(response == StubResponse(body: Data("c".utf8)))
    }
}
