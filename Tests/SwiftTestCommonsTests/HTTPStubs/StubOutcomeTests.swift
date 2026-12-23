import Foundation
import Testing
import SwiftTestCommons

struct StubOutcomeTests {
    private struct Item: Codable, Equatable {
        let id: Int
    }

    private func response(_ outcome: StubOutcome) throws -> StubResponse {
        guard case .response(let response) = outcome else { throw TestError("Expected a response") }
        return response
    }

    private func expected(_ body: String, _ contentType: String, _ statusCode: Int) -> StubResponse {
        StubResponse(statusCode: statusCode, headers: ["Content-Type": contentType], body: Data(body.utf8))
    }

    @Test func `response factories set the body, status code, and content type`() throws {
        let data = Data("raw".utf8)
        #expect(try response(.json("{}", statusCode: 201)) == expected("{}", "application/json", 201))
        #expect(try response(.json(encoding: [1], statusCode: 202)) == expected("[1]", "application/json", 202))
        #expect(try response(.text("hi", statusCode: 203)) == expected("hi", "text/plain", 203))
        #expect(
            try response(.data(data, contentType: "image/png", statusCode: 206)) == expected("raw", "image/png", 206))
        let chunked = try response(.chunks([data, data], contentType: "text/csv", statusCode: 207))
        #expect(chunked.chunks == [data, data])
        #expect(chunked.headers == ["Content-Type": "text/csv"])
        #expect(chunked.statusCode == 207)
        #expect(try response(.text("hi")).statusCode == 200)
    }

    @Test func `an empty response has no body, defaults to 204, and keeps custom headers`() throws {
        #expect(try response(.empty()) == StubResponse(statusCode: 204, chunks: []))
        let created = try response(.empty(statusCode: 201, headers: ["Location": "/items/1"]))
        #expect(created == StubResponse(statusCode: 201, headers: ["Location": "/items/1"], chunks: []))
    }

    @Test func `extra headers are added, and a content type in any case replaces the default`() throws {
        let tagged = try response(.json("{}", headers: ["ETag": "1"]))
        #expect(tagged.headers == ["Content-Type": "application/json", "ETag": "1"])
        let replaced = ["content-type": "application/problem+json"]
        #expect(try response(.json(encoding: Item(id: 1), headers: replaced)).headers == replaced)
    }

    @Test func `encoded values use the supplied encoder, and encoding failures throw`() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted
        let item = Item(id: 7)
        #expect(try response(.json(encoding: item, encoder: encoder)).body == encoder.encode(item))
        #expect(throws: EncodingError.self) { try StubOutcome.json(encoding: Double.nan) }
    }
}
