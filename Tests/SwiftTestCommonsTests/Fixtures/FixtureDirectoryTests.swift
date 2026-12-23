import Foundation
import Testing
import SwiftTestCommons

struct FixtureDirectoryTests {
    private struct Item: Decodable, Equatable {
        let itemName: String
    }

    @Test func fixturesAreReadBelowTheRootAndDecodeUTF8() throws {
        try withTemporaryDirectory { directory in
            try directory.write("hello", named: "nested/sample.txt")
            let fixtures = FixtureDirectory(root: directory.url)
            #expect(try fixtures.text(named: "nested/sample.txt") == "hello")
            try directory.write(Data([0xFF, 0xFE, 0xFD]), named: "binary.bin")
            #expect(throws: CocoaError.self) { try fixtures.text(named: "binary.bin") }
            #expect(try fixtures.data(named: "binary.bin") == Data([0xFF, 0xFE, 0xFD]))
        }
    }

    @Test(arguments: ["../outside", "missing", "", "/etc/hosts"])
    func missingAndEscapingNamesThrow(name: String) throws {
        try withTemporaryDirectory { directory in
            let fixtures = FixtureDirectory(root: directory.url)
            #expect(throws: CocoaError.self) { try fixtures.data(named: name) }
        }
    }

    @Test func locationsStayBelowTheRoot() throws {
        try withTemporaryDirectory { directory in
            let written = try directory.write("hello", named: "nested/sample.txt")
            let fixtures = FixtureDirectory(root: directory.url)
            #expect(try fixtures.url(named: "nested/sample.txt") == written)
            #expect(throws: CocoaError(.fileReadInvalidFileName)) { try fixtures.url(named: "../outside") }
        }
    }

    @Test func jsonFixturesUseTheSuppliedDecoder() throws {
        try withTemporaryDirectory { directory in
            try directory.write(#"{"item_name":"first"}"#, named: "item.json")
            let fixtures = FixtureDirectory(root: directory.url)
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            #expect(try fixtures.json(Item.self, named: "item.json", decoder: decoder) == Item(itemName: "first"))
            #expect(throws: DecodingError.self) { try fixtures.json(Item.self, named: "item.json") }
        }
    }

    @Test func bundleFixturesResolveBelowTheResourceRoot() throws {
        let resources = try #require(Bundle.main.resourceURL)
        #expect(try FixtureDirectory(bundle: .main).root == resources)
        let nested = try FixtureDirectory(bundle: .main, subdirectory: "Fixtures")
        #expect(nested.root == resources.appendingPathComponent("Fixtures", isDirectory: true))
    }
}
