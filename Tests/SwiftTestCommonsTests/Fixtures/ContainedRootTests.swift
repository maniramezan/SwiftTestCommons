import Foundation
import Testing

@testable import SwiftTestCommons

struct ContainedRootTests {
    @Test(arguments: ["", "/etc/hosts", "..", "../sibling", "nested/../../escape"])
    func pathsOutsideTheRootAreRejected(name: String) throws {
        try withTemporaryDirectory { directory in
            #expect(ContainedRoot(directory.url).url(named: name) == nil)
        }
    }

    @Test func nestedRelativePathsResolveBeneathTheRoot() throws {
        try withTemporaryDirectory { directory in
            let file = try #require(ContainedRoot(directory.url).url(named: "nested/./fixture.json"))
            #expect(file.lastPathComponent == "fixture.json")
            #expect(file.deletingLastPathComponent().lastPathComponent == "nested")
        }
    }

    @Test func symbolicLinksCannotLeaveTheRoot() throws {
        try withTemporaryDirectory { directory in
            let secret = try directory.write("outside", named: "outside.txt")
            let root = directory.url.appendingPathComponent("root", isDirectory: true)
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            try FileManager.default.createSymbolicLink(
                at: root.appendingPathComponent("link.txt"), withDestinationURL: secret)
            #expect(ContainedRoot(root).url(named: "link.txt") == nil)
        }
    }

    @Test func retargetingTheRootChangesSubsequentLookups() throws {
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

    @Test func aRootThatBecomesALinkLaterStillResolves() throws {
        try withTemporaryDirectory { directory in
            let target = try directory.write("value", named: "target/fixture.txt").deletingLastPathComponent()
            let link = directory.url.appendingPathComponent("link")
            let root = ContainedRoot(link)
            try FileManager.default.createSymbolicLink(at: link, withDestinationURL: target)
            let file = try #require(root.url(named: "fixture.txt"))
            #expect(try String(contentsOf: file, encoding: .utf8) == "value")
            #expect(root.url(named: "../escape") == nil)
        }
    }
}
