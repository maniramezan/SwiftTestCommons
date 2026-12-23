import Foundation

/// A directory that resolves relative paths and rejects those that leave it.
///
/// Each lookup follows the current destination of the directory. Links are read one path component
/// at a time, because Foundation stops resolving at the first component that does not exist and
/// would report a missing file behind an escaping link as contained.
struct ContainedRoot: Sendable {
    /// The number of symbolic links one lookup may follow, so a cycle of links ends.
    static let maxLinks = 40

    private let root: URL

    init(_ root: URL) {
        self.root = root
    }

    /// Resolves a relative path beneath the root, or returns nil when it is empty, absolute, or
    /// leaves the root at any component through `..` or a symbolic link.
    ///
    /// Nothing at the path needs to exist. A link counts as leaving when its destination is
    /// outside the root, whether or not that destination exists.
    func url(named name: String) -> URL? {
        guard !name.isEmpty, !name.hasPrefix("/") else { return nil }
        var links = 0
        guard let base = Self.resolve(root.absoluteURL.path, from: [], links: &links) else { return nil }
        var resolved = base
        for component in name.split(separator: "/") {
            guard let next = Self.resolve(String(component), from: resolved, links: &links),
                next.starts(with: base)
            else {
                return nil
            }
            resolved = next
        }
        guard resolved.count > base.count else { return nil }
        // Foundation's own form of the root keeps results comparable with URLs built from it: on
        // macOS it leaves out the `/private` prefix that the links in `/var` and `/tmp` lead to.
        return resolved.dropFirst(base.count).reduce(root.standardizedFileURL.resolvingSymlinksInPath()) {
            $0.appendingPathComponent($1)
        }
    }

    /// Follows `path` from a directory without symbolic links, reading every link on the way.
    /// - Returns: The path components of the destination, or nil after too many links.
    private static func resolve(_ path: String, from directory: [String], links: inout Int) -> [String]? {
        var resolved = path.hasPrefix("/") ? [] : directory
        var pending = Array(path.split(separator: "/").reversed())
        while let component = pending.popLast() {
            if component == "." { continue }
            if component == ".." {
                _ = resolved.popLast()
                continue
            }
            let candidate = resolved + [String(component)]
            let location = "/" + candidate.joined(separator: "/")
            guard let destination = try? FileManager.default.destinationOfSymbolicLink(atPath: location) else {
                resolved = candidate
                continue
            }
            links += 1
            guard links <= maxLinks else { return nil }
            if destination.hasPrefix("/") { resolved = [] }
            pending.append(contentsOf: destination.split(separator: "/").reversed())
        }
        return resolved
    }
}
