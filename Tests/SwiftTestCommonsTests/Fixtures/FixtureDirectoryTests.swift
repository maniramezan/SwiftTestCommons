import Foundation
import Testing
import SwiftTestCommons

struct FixtureDirectoryTests {
    private struct Item: Decodable, Equatable {
        let itemName: String
    }

    @Test func `nested fixtures are read as text or data, and text that is not UTF-8 throws`() throws {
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
    func `missing, empty, absolute, and escaping names throw when read`(name: String) throws {
        try withTemporaryDirectory { directory in
            let fixtures = FixtureDirectory(root: directory.url)
            #expect(throws: CocoaError.self) { try fixtures.data(named: name) }
        }
    }

    @Test func `a fixture URL resolves below the root and an escaping name throws`() throws {
        try withTemporaryDirectory { directory in
            let written = try directory.write("hello", named: "nested/sample.txt")
            let fixtures = FixtureDirectory(root: directory.url)
            #expect(try fixtures.url(named: "nested/sample.txt") == written)
            #expect(throws: CocoaError(.fileReadInvalidFileName)) { try fixtures.url(named: "../outside") }
        }
    }

    @Test(arguments: ["link", "link/new.txt", "dangling"])
    func `links out of the root are rejected even when their destination does not exist`(name: String) throws {
        try withTemporaryDirectory { directory in
            try directory.write("outside", named: "outside/secret.txt")
            let root = try directory.write("inside", named: "root/fixture.txt").deletingLastPathComponent()
            for (link, destination) in [("link", "../outside"), ("dangling", "../outside/missing")] {
                try FileManager.default.createSymbolicLink(
                    atPath: root.appendingPathComponent(link).path, withDestinationPath: destination)
            }
            let fixtures = FixtureDirectory(root: root)
            #expect(try fixtures.text(named: "fixture.txt") == "inside")
            #expect(throws: CocoaError(.fileReadInvalidFileName)) { try fixtures.url(named: name) }
        }
    }

    @Test func `lookups follow the root after its symlink is retargeted`() throws {
        try withTemporaryDirectory { directory in
            let first = try directory.write("first", named: "first/item").deletingLastPathComponent()
            let second = try directory.write("second", named: "second/item").deletingLastPathComponent()
            let link = directory.url.appendingPathComponent("current")
            let manager = FileManager.default
            try manager.createSymbolicLink(at: link, withDestinationURL: first)
            let fixtures = FixtureDirectory(root: link)
            #expect(try fixtures.text(named: "item") == "first")
            try manager.removeItem(at: link)
            #expect(throws: CocoaError.self) { try fixtures.text(named: "item") }
            try manager.createSymbolicLink(at: link, withDestinationURL: second)
            #expect(try fixtures.text(named: "item") == "second")
        }
    }

    @Test func `JSON fixtures decode with the supplied decoder`() throws {
        try withTemporaryDirectory { directory in
            try directory.write(#"{"item_name":"first"}"#, named: "item.json")
            let fixtures = FixtureDirectory(root: directory.url)
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            #expect(try fixtures.json(Item.self, named: "item.json", decoder: decoder) == Item(itemName: "first"))
            #expect(throws: DecodingError.self) { try fixtures.json(Item.self, named: "item.json") }
        }
    }

    @Test func `a bundle's fixtures resolve below its resource folder and optional subdirectory`() throws {
        let resources = try #require(Bundle.main.resourceURL)
        #expect(try FixtureDirectory(bundle: .main).root == resources)
        let nested = try FixtureDirectory(bundle: .main, subdirectory: "Fixtures")
        #expect(nested.root == resources.appendingPathComponent("Fixtures", isDirectory: true))
    }
}
