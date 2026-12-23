import Foundation

/// An independently owned scratch directory.
///
/// Prefer ``withTemporaryDirectory(prefix:_:)``, which removes the directory for you and
/// reports cleanup errors. Create a value directly when its lifetime does not fit one scope,
/// and end it with ``remove()``.
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Creating a directory
/// - ``init(prefix:)``
/// - ``url``
///
/// ### Writing files
/// - ``write(_:named:)-(Data,_)``
/// - ``write(_:named:)-(String,_)``
///
/// ### Removing the directory
/// - ``remove()``
public struct TemporaryDirectory: Sendable {
    /// The unique directory URL, created beneath the system temporary directory.
    public let url: URL
    private let contained: ContainedRoot

    /// Creates an empty directory with a UUID name, optionally labeled for diagnostics.
    ///
    /// Copies of this value refer to the same directory; they do not create
    /// independent resources. Cleanup is explicit, not tied to deinitialization.
    /// - Parameter prefix: An optional label placed before the UUID, such as a test name,
    ///   to identify leftover directories. It must be nonempty and contain no `/`.
    /// - Throws: An invalid-filename error for an unusable prefix, or a file-system
    ///   error if the directory cannot be created.
    public init(prefix: String? = nil) throws {
        var name = UUID().uuidString
        if let prefix {
            guard !prefix.isEmpty, !prefix.contains("/"), prefix != ".", prefix != ".." else {
                throw CocoaError(.fileWriteInvalidFileName)
            }
            name = "\(prefix)-\(name)"
        }
        url = FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false)
        contained = ContainedRoot(url)
    }

    /// Writes a file beneath this scratch directory, creating parent folders.
    ///
    /// An existing file is replaced. The write is not atomic: do not read the file concurrently.
    /// - Parameters:
    ///   - data: The bytes to write.
    ///   - name: A relative path. One that leaves the directory through `..` or a symbolic link
    ///     is rejected, even when nothing exists at the link's destination.
    /// - Returns: The file URL.
    /// - Throws: A file-system error or an invalid relative-path error.
    @discardableResult
    public func write(_ data: Data, named name: String) throws -> URL {
        guard let file = contained.url(named: name) else {
            throw CocoaError(.fileWriteInvalidFileName)
        }
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: file)
        return file
    }

    /// Writes UTF-8 text to a file beneath this scratch directory, creating parent folders.
    ///
    /// An existing file is replaced. The write is not atomic: do not read the file concurrently.
    /// - Parameters:
    ///   - text: The text to write.
    ///   - name: A relative path. One that leaves the directory through `..` or a symbolic link
    ///     is rejected, even when nothing exists at the link's destination.
    /// - Returns: The file URL.
    /// - Throws: A file-system error or an invalid relative-path error.
    @discardableResult
    public func write(_ text: String, named name: String) throws -> URL {
        try write(Data(text.utf8), named: name)
    }

    /// Removes the directory and its contents. Already-removed directories are harmless.
    ///
    /// Finish operations using ``url`` before calling this method. The directory
    /// is not recreated afterward, and concurrent removal is not coordinated.
    /// - Throws: A file-system error other than a missing-directory error.
    public func remove() throws {
        do {
            try FileManager.default.removeItem(at: url)
        } catch CocoaError.fileNoSuchFile {
            return
        }
    }
}
