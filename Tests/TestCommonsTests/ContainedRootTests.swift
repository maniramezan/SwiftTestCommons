import Foundation
import Testing

@testable import TestCommons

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
