import Foundation

/// A directory that resolves relative paths and rejects those that leave it.
///
/// Each lookup follows the current destination of the directory.
struct ContainedRoot: Sendable {
    private let root: URL

    init(_ root: URL) {
        self.root = root
    }

    /// Resolves a relative path beneath the root, or returns nil when it is empty, absolute,
    /// or escapes the root through `..` components or symbolic links.
    func url(named name: String) -> URL? {
        guard !name.isEmpty, !name.hasPrefix("/") else {
            return nil
        }
        let base = Self.resolve(root)
        let file = Self.resolve(base.appendingPathComponent(name))
        return file.path.hasPrefix(base.path + "/") ? file : nil
    }

    private static func resolve(_ url: URL) -> URL {
        url.standardizedFileURL.resolvingSymlinksInPath()
    }
}
