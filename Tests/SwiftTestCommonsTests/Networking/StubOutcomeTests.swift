import Foundation
import Testing
import SwiftTestCommons

struct StubOutcomeTests {
    private func response(_ outcome: StubOutcome) -> StubResponse? {
        guard case .response(let response) = outcome else { return nil }
        return response
    }

    @Test func factoriesForwardToTheResponseFactories() throws {
        let data = Data("raw".utf8)
        #expect(response(.json("{}", statusCode: 201)) == .json("{}", statusCode: 201))
        #expect(response(try .json(encoding: [1], statusCode: 202)) == .json("[1]", statusCode: 202))
        #expect(response(.text("hi", statusCode: 203)) == .text("hi", statusCode: 203))
        #expect(
            response(.data(data, contentType: "image/png", statusCode: 206))
                == .data(data, contentType: "image/png", statusCode: 206))
        #expect(
            response(.chunks([data, data], contentType: "text/csv", statusCode: 207))
                == .chunks([data, data], contentType: "text/csv", statusCode: 207))
        #expect(response(.empty(statusCode: 404)) == .empty(statusCode: 404))
    }
}
