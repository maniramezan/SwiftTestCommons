import Foundation
import Testing
import SwiftTestCommons

struct TemporaryDirectoryTests {
    @Test(arguments: ["", "a/b", ".", ".."])
    func unusablePrefixesAreRejected(prefix: String) {
        #expect(throws: CocoaError.self) { try TemporaryDirectory(prefix: prefix) }
    }

    @Test func directoriesAreIndependentAndCleanupIsRepeatable() throws {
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

    @Test func writesCreateParentsReplaceFilesAndStayInside() throws {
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
}
