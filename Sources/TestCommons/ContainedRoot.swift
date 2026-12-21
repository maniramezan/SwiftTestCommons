import Foundation

/// A directory that resolves relative paths and rejects those that leave it.
///
/// The directory's symbolic links are resolved once, not for every path.
struct ContainedRoot: Sendable {
    private let root: URL
    private let base: URL

    init(_ root: URL) {
        self.root = root
        base = Self.resolve(root)
    }

    /// Resolves a relative path beneath the root, or returns nil when it is empty, absolute,
    /// or escapes the root through `..` components or symbolic links.
    func url(named name: String) -> URL? {
        guard !name.isEmpty, !name.hasPrefix("/") else {
            return nil
        }
        if let file = Self.contained(name, in: base) {
            return file
        }
        // The root may have become a symbolic link after this value was created.
        let current = Self.resolve(root)
        return current == base ? nil : Self.contained(name, in: current)
    }

    private static func contained(_ name: String, in base: URL) -> URL? {
        let file = resolve(base.appendingPathComponent(name))
        return file.path.hasPrefix(base.path + "/") ? file : nil
    }

    private static func resolve(_ url: URL) -> URL {
        url.standardizedFileURL.resolvingSymlinksInPath()
    }
}
