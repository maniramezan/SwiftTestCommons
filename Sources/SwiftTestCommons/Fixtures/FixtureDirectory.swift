import Foundation

/// Reads fixtures beneath an explicit resource root without scanning bundles.
///
/// Names are relative paths. A path that leaves the root through `..` or a symbolic link is
/// rejected, even when nothing exists at the link's destination. Each lookup resolves the current destination of the root.
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Creating a reader
/// - ``init(root:)``
/// - ``init(bundle:subdirectory:)``
///
/// ### Locating fixtures
/// - ``root``
/// - ``url(named:)``
///
/// ### Reading fixtures
/// - ``data(named:)``
/// - ``text(named:)``
/// - ``json(_:named:decoder:)``
public struct FixtureDirectory: Sendable {
    /// The resource directory containing the fixtures.
    public let root: URL
    private let contained: ContainedRoot

    /// Creates a fixture reader for a caller-owned resource directory.
    /// - Parameter root: A file URL; the directory need not exist yet.
    public init(root: URL) {
        self.root = root
        contained = ContainedRoot(root)
    }

    /// Creates a reader for the explicitly supplied bundle.
    /// - Parameters:
    ///   - bundle: The owning bundle, typically `Bundle.module` in a package test.
    ///   - subdirectory: An optional folder below its resource root.
    /// - Throws: `CocoaError.fileNoSuchFile` when the bundle has no resource root.
    public init(bundle: Bundle, subdirectory: String? = nil) throws(CocoaError) {
        guard let root = bundle.resourceURL else {
            throw CocoaError(.fileNoSuchFile)
        }
        self.init(root: subdirectory.map { root.appendingPathComponent($0, isDirectory: true) } ?? root)
    }

    /// Returns the location of a fixture, for code that takes a file URL.
    /// - Parameter name: A relative path beneath the root.
    /// - Returns: The file URL with symbolic links resolved. The file need not exist.
    /// - Throws: `CocoaError.fileReadInvalidFileName` when the name is empty, absolute, or
    ///   leaves the root.
    public func url(named name: String) throws(CocoaError) -> URL {
        guard let file = contained.url(named: name) else {
            throw CocoaError(.fileReadInvalidFileName)
        }
        return file
    }

    /// Loads the bytes of a fixture.
    /// - Parameter name: A relative path beneath the root.
    /// - Returns: The fixture contents.
    /// - Throws: A file-system error, including missing fixtures or invalid paths.
    public func data(named name: String) throws -> Data {
        try Data(contentsOf: url(named: name))
    }

    /// Loads a UTF-8 text fixture.
    /// - Parameter name: A relative path beneath the root.
    /// - Returns: The decoded text, preserving whitespace.
    /// - Throws: A file-system error or a UTF-8 decoding error.
    public func text(named name: String) throws -> String {
        guard let text = String(data: try data(named: name), encoding: .utf8) else {
            throw CocoaError(.fileReadInapplicableStringEncoding)
        }
        return text
    }

    /// Loads and decodes a JSON fixture.
    /// - Parameters:
    ///   - type: The type to decode.
    ///   - name: A relative path beneath the root.
    ///   - decoder: The decoder, including caller-specific date and key strategies.
    /// - Returns: The decoded value.
    /// - Throws: A file-system error or any decoding error.
    public func json<Value: Decodable>(
        _ type: Value.Type = Value.self, named name: String, decoder: JSONDecoder = JSONDecoder()
    ) throws -> Value {
        try decoder.decode(type, from: data(named: name))
    }
}
