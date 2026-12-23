import Foundation
import Testing
import SwiftTestCommons

struct SnapshotReferenceDirectoryTests {
    @Test func `references beside the source file win over bundled ones`() throws {
        try withTemporaryDirectory { directory in
            let source = directory.url.appendingPathComponent("Sources")
            let resources = directory.url.appendingPathComponent("Resources")
            let local = try makeReferences(in: source)
            _ = try makeReferences(in: resources)
            #expect(
                SnapshotReferenceDirectory.resolve(
                    for: source.appendingPathComponent("ExampleTests.swift").path,
                    resourceDirectories: [resources]) == local)
        }
    }

    @Test(arguments: [true, false])
    func `bundled references are used when the source folder has none or is missing`(sourceExists: Bool) throws {
        try withTemporaryDirectory { directory in
            let source = directory.url.appendingPathComponent("Sources")
            if sourceExists {
                try FileManager.default.createDirectory(at: source, withIntermediateDirectories: true)
            }
            let resources = directory.url.appendingPathComponent("Resources")
            let expected = try makeReferences(in: resources)
            #expect(
                SnapshotReferenceDirectory.resolve(
                    for: source.appendingPathComponent("ExampleTests.swift").path,
                    resourceDirectories: [resources]) == expected)
        }
    }

    @Test func `only the supplied resource folders are searched, in order`() throws {
        try withTemporaryDirectory { directory in
            let first = directory.url.appendingPathComponent("First")
            let second = directory.url.appendingPathComponent("Second")
            let expected = try makeReferences(in: first, name: "References")
            _ = try makeReferences(in: second, name: "References")
            let path = directory.url.appendingPathComponent("Missing/ExampleTests.swift").path
            #expect(SnapshotReferenceDirectory.resolve(for: path) == nil)
            #expect(
                SnapshotReferenceDirectory.resolve(
                    for: path, resourceDirectories: [first, second], directoryName: "References") == expected)
        }
    }

    @Test func `a regular file is not accepted as a reference directory`() throws {
        try withTemporaryDirectory { directory in
            let references = directory.url.appendingPathComponent("__Snapshots__")
            try FileManager.default.createDirectory(at: references, withIntermediateDirectories: true)
            try Data().write(to: references.appendingPathComponent("ExampleTests"))
            #expect(
                SnapshotReferenceDirectory.resolve(
                    for: directory.url.appendingPathComponent("ExampleTests.swift").path) == nil)
        }
    }

    private func makeReferences(in root: URL, name: String = "__Snapshots__") throws -> URL {
        let url = root.appendingPathComponent(name, isDirectory: true)
            .appendingPathComponent("ExampleTests", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}
