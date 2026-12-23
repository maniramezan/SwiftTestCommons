import Foundation
import Testing
import SwiftTestCommons

struct StubResponseTests {
    private struct Item: Codable, Equatable {
        let id: Int
    }

    @Test func encodedJSONSetsTheBodyAndHeader() throws {
        let response = try StubResponse.json(encoding: Item(id: 7), statusCode: 201)
        #expect(response.statusCode == 201)
        #expect(response.headers["Content-Type"] == "application/json")
        #expect(try JSONDecoder().decode(Item.self, from: response.body) == Item(id: 7))
    }

    @Test func encodingErrorsPropagate() {
        #expect(throws: EncodingError.self) { try StubResponse.json(encoding: Double.nan) }
    }

    @Test func rawDataKeepsItsContentType() {
        let response = StubResponse.data(Data([1, 2]), contentType: "image/png", statusCode: 206)
        #expect(response == StubResponse(statusCode: 206, headers: ["Content-Type": "image/png"], body: Data([1, 2])))
    }

    @Test func theBodyJoinsAndReplacesChunks() {
        var response = StubResponse.chunks([Data("a".utf8), Data("b".utf8)], contentType: "text/event-stream")
        #expect(response.body == Data("ab".utf8))
        #expect(response.headers["Content-Type"] == "text/event-stream")
        response.body = Data("c".utf8)
        #expect(response.chunks == [Data("c".utf8)])
    }

    @Test func emptyResponsesHaveNoBody() {
        #expect(StubResponse.empty().statusCode == 204)
        #expect(StubResponse.empty(statusCode: 404).statusCode == 404)
        #expect(StubResponse.empty().body.isEmpty)
        #expect(StubResponse.empty().headers.isEmpty)
    }
}
