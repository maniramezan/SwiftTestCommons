import Foundation
import Testing
import SwiftTestCommons

struct TemporaryDirectoryTests {
    @Test(arguments: ["", "a/b", ".", ".."])
    func `empty prefixes, dot names, and prefixes with a slash are rejected`(prefix: String) {
        #expect(throws: CocoaError.self) { try TemporaryDirectory(prefix: prefix) }
    }

    @Test func `removing a directory deletes only its own contents and can be repeated`() throws {
        try withTemporaryDirectory { other in
            let directory = try TemporaryDirectory()
            #expect(directory.url != other.url)
            let child = try directory.write("payload", named: "nested/payload.txt")
            try directory.remove()
            #expect(!FileManager.default.fileExists(atPath: child.path))
            #expect(!FileManager.default.fileExists(atPath: directory.url.path))
            #expect(FileManager.default.fileExists(atPath: other.url.path))
            try directory.remove()
        }
    }

    @Test func `writes create parent folders, replace files, and reject names outside the directory`() throws {
        try withTemporaryDirectory { directory in
            let file = try directory.write(Data("a longer payload".utf8), named: "nested/sample.txt")
            #expect(file.lastPathComponent == "sample.txt")
            #expect(try Data(contentsOf: file) == Data("a longer payload".utf8))
            #expect(try directory.write("short", named: "nested/sample.txt") == file)
            #expect(try String(contentsOf: file, encoding: .utf8) == "short")
            #expect(throws: CocoaError(.fileWriteInvalidFileName)) {
                try directory.write(Data(), named: "../outside")
            }
        }
    }

    @Test(arguments: ["link/new.txt", "link/nested/new.txt", "dangling", "file"])
    func `writes through links out of the directory throw and change nothing outside`(name: String) throws {
        try withTemporaryDirectory { outside in
            let existing = try outside.write("original", named: "existing.txt")
            try withTemporaryDirectory { directory in
                let links = [
                    "link": outside.url, "dangling": outside.url.appendingPathComponent("missing"), "file": existing,
                ]
                for (link, destination) in links {
                    try FileManager.default.createSymbolicLink(
                        at: directory.url.appendingPathComponent(link), withDestinationURL: destination)
                }
                #expect(throws: CocoaError(.fileWriteInvalidFileName)) { try directory.write("changed", named: name) }
            }
            #expect(try FileManager.default.contentsOfDirectory(atPath: outside.url.path) == ["existing.txt"])
            #expect(try String(contentsOf: existing, encoding: .utf8) == "original")
        }
    }

    @Test func `writes follow the directory after it is replaced by a symlink`() throws {
        try withTemporaryDirectory { other in
            let directory = try TemporaryDirectory()
            defer { try? directory.remove() }
            try directory.write("first", named: "item")
            try FileManager.default.removeItem(at: directory.url)
            try FileManager.default.createSymbolicLink(at: directory.url, withDestinationURL: other.url)
            try directory.write("second", named: "nested/item")
            let moved = other.url.appendingPathComponent("nested/item")
            #expect(try String(contentsOf: moved, encoding: .utf8) == "second")
        }
    }
}
