import Foundation
import Testing

@testable import SwiftTestCommons

struct ContainedRootTests {
    /// Runs `body` with a root directory and a sibling directory outside it.
    private func withRoot(_ body: (_ root: URL, _ outside: URL) throws -> Void) throws {
        try withTemporaryDirectory { directory in
            let folders = ["root", "outside"].map { directory.url.appendingPathComponent($0, isDirectory: true) }
            for folder in folders {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
            }
            try body(folders[0], folders[1])
        }
    }

    private func link(_ name: String, in root: URL, to destination: String) throws {
        try FileManager.default.createSymbolicLink(
            atPath: root.appendingPathComponent(name).path, withDestinationPath: destination)
    }

    @Test(arguments: ["", "/etc/hosts", ".", "..", "../sibling", "nested/../../escape", "../root/file", "nested/.."])
    func `empty, absolute, and escaping paths, and paths to the root itself, are rejected`(name: String) throws {
        try withRoot { root, _ in
            #expect(ContainedRoot(root).url(named: name) == nil)
        }
    }

    @Test func `a nested path with redundant components resolves beneath the root`() throws {
        try withRoot { root, _ in
            let file = try #require(ContainedRoot(root).url(named: "nested/./other/..//fixture.json"))
            #expect(file.path == root.appendingPathComponent("nested/fixture.json").path)
        }
    }

    @Test(arguments: ["file", "file/new.txt", "directory", "directory/new.txt", "directory/deep/new.txt"])
    func `paths through absolute links to existing items outside the root are rejected`(name: String) throws {
        try withRoot { root, outside in
            let file = outside.appendingPathComponent("secret.txt")
            try Data("secret".utf8).write(to: file)
            try link("file", in: root, to: file.path)
            try link("directory", in: root, to: outside.path)
            #expect(ContainedRoot(root).url(named: name) == nil)
        }
    }

    @Test(arguments: ["missing", "missing/new.txt", "relative", "relative/new.txt", "chained", "chained/new.txt"])
    func `paths through dangling links out of the root are rejected`(name: String) throws {
        try withRoot { root, outside in
            try link("missing", in: root, to: outside.appendingPathComponent("missing").path)
            try link("relative", in: root, to: "../outside/missing")
            try link("chained", in: root, to: "relative")
            #expect(ContainedRoot(root).url(named: name) == nil)
        }
    }

    @Test func `a path that leaves the root through a link and comes back is rejected`() throws {
        try withRoot { root, outside in
            try link("out", in: root, to: outside.path)
            try link("back", in: outside, to: root.path)
            #expect(ContainedRoot(root).url(named: "out/back/file") == nil)
        }
    }

    @Test func `links that stay within the root are followed, including dangling ones`() throws {
        try withRoot { root, _ in
            try FileManager.default.createDirectory(
                at: root.appendingPathComponent("a/b"), withIntermediateDirectories: true)
            try link("relative", in: root, to: "a/b")
            try link("absolute", in: root, to: root.appendingPathComponent("a/b").path)
            try link("dangling", in: root, to: "a/missing")
            let contained = ContainedRoot(root)
            let expected = root.appendingPathComponent("a/b/file").path
            #expect(contained.url(named: "relative/file")?.path == expected)
            #expect(contained.url(named: "absolute/file")?.path == expected)
            #expect(contained.url(named: "dangling")?.path == root.appendingPathComponent("a/missing").path)
            // A parent component applies to the link's destination, as it does when opening a file.
            #expect(contained.url(named: "relative/../file")?.path == root.appendingPathComponent("a/file").path)
        }
    }

    @Test func `link cycles are rejected in the path and in the root`() throws {
        try withRoot { root, _ in
            try link("first", in: root, to: "second")
            try link("second", in: root, to: "first")
            #expect(ContainedRoot(root).url(named: "first") == nil)
            #expect(ContainedRoot(root.appendingPathComponent("first")).url(named: "file") == nil)
        }
    }

    @Test func `a root that becomes a symlink later resolves to its destination`() throws {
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
