/// Runs a synchronous test with a scratch directory that is removed afterward.
///
/// ```swift
/// try withTemporaryDirectory { directory in
///     let file = try directory.write("{}", named: "settings.json")
///     #expect(try Settings(contentsOf: file).isEmpty)
/// }
/// ```
///
/// The directory is removed when `body` returns or throws. If `body` succeeds and the removal
/// fails, the removal error is thrown; if both fail, the error from `body` is thrown.
///
/// Available on every platform the package supports, including Linux.
/// - Parameters:
///   - prefix: An optional label placed before the directory's unique name, such as a test name.
///   - body: Uses the directory.
/// - Returns: The value `body` returns.
/// - Throws: An error creating or removing the directory, or an error thrown by `body`.
public func withTemporaryDirectory<Output>(
    prefix: String? = nil, _ body: (TemporaryDirectory) throws -> Output
) throws -> Output {
    let directory = try TemporaryDirectory(prefix: prefix)
    let output: Output
    do {
        output = try body(directory)
    } catch {
        try? directory.remove()
        throw error
    }
    try directory.remove()
    return output
}

/// Runs an asynchronous test with a scratch directory that is removed afterward.
///
/// The directory is removed when `body` returns or throws, so finish all work that uses it
/// inside `body`. If `body` succeeds and the removal fails, the removal error is thrown; if both
/// fail, the error from `body` is thrown.
///
/// Available on every platform the package supports, including Linux.
/// - Parameters:
///   - prefix: An optional label placed before the directory's unique name, such as a test name.
///   - isolation: The caller's actor; leave the default.
///   - body: Uses the directory, in the caller's isolation.
/// - Returns: The value `body` returns.
/// - Throws: An error creating or removing the directory, or an error thrown by `body`.
public func withTemporaryDirectory<Output>(
    prefix: String? = nil, isolation: isolated (any Actor)? = #isolation,
    _ body: (TemporaryDirectory) async throws -> Output
) async throws -> Output {
    let directory = try TemporaryDirectory(prefix: prefix)
    let output: Output
    do {
        output = try await body(directory)
    } catch {
        try? directory.remove()
        throw error
    }
    try directory.remove()
    return output
}
