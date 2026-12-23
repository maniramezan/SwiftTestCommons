import Foundation
import Testing

@testable import SwiftTestCommons

#if canImport(FoundationNetworking)
    import FoundationNetworking
#endif

struct StubURLProtocolTests {
    private let url: URL

    init() throws {
        url = try #require(URL(string: "https://example.test/items?page=1"))
    }

    @Test func `every pooled protocol class is distinct and has its own slot`() {
        #expect(StubURLProtocol.slot == -1)
        #expect(StubURLProtocol.pool.enumerated().allSatisfy { index, type in type.slot == index })
        #expect(Set(StubURLProtocol.pool.map { ObjectIdentifier($0) }).count == StubURLProtocol.pool.count)
    }

    @Test func `a request without a slot fails instead of reaching the network`() async {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: configuration)
        defer { session.invalidateAndCancel() }
        await #expect {
            try await session.data(from: url)
        } throws: { error in
            (error as? URLError)?.code == .unsupportedURL
        }
    }
}
