import Foundation
import Testing
import SwiftTestCommons

@MainActor
struct WithTemporaryDirectoryTests {
    /// Proves the body stays in the caller's isolation and may return non-sendable values.
    private final class Model {
        var url: URL?
    }

    private func exists(_ url: URL?) -> Bool {
        url.map { FileManager.default.fileExists(atPath: $0.path) } ?? false
    }

    @Test func `the directory name has the prefix and is removed after a synchronous body`() throws {
        let url = try withTemporaryDirectory(prefix: "ExampleTests") { directory in
            #expect(exists(directory.url))
            return directory.url
        }
        #expect(url.lastPathComponent.hasPrefix("ExampleTests-"))
        #expect(!exists(url))
    }

    @Test func `the directory is removed after an asynchronous body`() async throws {
        let model = Model()
        let returned = try await withTemporaryDirectory { directory in
            await Task.yield()
            model.url = directory.url
            #expect(exists(directory.url))
            return model
        }
        #expect(returned === model)
        #expect(model.url != nil)
        #expect(!exists(model.url))
    }

    @Test func `the directory is removed when a synchronous or asynchronous body throws`() async {
        let model = Model()
        #expect(throws: TestError("sync")) {
            try withTemporaryDirectory { directory in
                model.url = directory.url
                throw TestError("sync")
            }
        }
        #expect(model.url != nil)
        #expect(!exists(model.url))
        model.url = nil
        await #expect(throws: TestError("async")) {
            try await withTemporaryDirectory { directory in
                await Task.yield()
                model.url = directory.url
                throw TestError("async")
            }
        }
        #expect(model.url != nil)
        #expect(!exists(model.url))
    }

    #if canImport(Darwin)
        // Linux test containers often run as root, which ignores directory permissions.
        @Test func `a failed cleanup throws, unless the body already threw its own error`() throws {
            let model = Model()
            func lock(_ directory: TemporaryDirectory) throws {
                let folder = try directory.write("kept", named: "locked/file.txt").deletingLastPathComponent()
                try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: folder.path)
                model.url = folder
            }
            func unlockAndRemove() throws {
                let folder = try #require(model.url)
                try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder.path)
                try FileManager.default.removeItem(at: folder.deletingLastPathComponent())
            }

            #expect(throws: CocoaError.self) { try withTemporaryDirectory { try lock($0) } }
            try unlockAndRemove()
            #expect(throws: TestError("body")) {
                try withTemporaryDirectory { directory in
                    try lock(directory)
                    throw TestError("body")
                }
            }
            try unlockAndRemove()
        }
    #endif
}
