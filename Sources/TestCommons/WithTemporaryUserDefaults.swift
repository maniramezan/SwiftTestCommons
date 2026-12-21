/// Runs a synchronous test with an isolated preferences suite that is cleared afterward.
///
/// ```swift
/// try withTemporaryUserDefaults(values: ["launchCount": 3]) { preferences in
///     let counter = LaunchCounter(defaults: preferences.defaults)
///     #expect(counter.count == 3)
/// }
/// ```
///
/// The suite is cleared when `body` returns or throws.
///
/// Available on every platform the package supports, including Linux.
/// - Parameters:
///   - values: Property-list values to store before `body` runs.
///   - body: Uses the preferences.
/// - Returns: The value `body` returns.
/// - Throws: ``TemporaryUserDefaults/CreationError``, or an error thrown by `body`.
public func withTemporaryUserDefaults<Output>(
    values: [String: any Sendable] = [:], _ body: (TemporaryUserDefaults) throws -> Output
) throws -> Output {
    let preferences = try TemporaryUserDefaults(values: values)
    defer { preferences.remove() }
    return try body(preferences)
}

/// Runs an asynchronous test with an isolated preferences suite that is cleared afterward.
///
/// The suite is cleared when `body` returns or throws, so finish all work that uses it inside
/// `body`.
///
/// Available on every platform the package supports, including Linux.
/// - Parameters:
///   - values: Property-list values to store before `body` runs.
///   - isolation: The caller's actor; leave the default.
///   - body: Uses the preferences, in the caller's isolation.
/// - Returns: The value `body` returns.
/// - Throws: ``TemporaryUserDefaults/CreationError``, or an error thrown by `body`.
public func withTemporaryUserDefaults<Output>(
    values: [String: any Sendable] = [:],
    isolation: isolated (any Actor)? = #isolation,
    _ body: (TemporaryUserDefaults) async throws -> Output
) async throws -> Output {
    let preferences = try TemporaryUserDefaults(values: values)
    defer { preferences.remove() }
    return try await body(preferences)
}
