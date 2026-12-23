/// A lightweight error for exercising failure paths without a domain dependency.
///
/// Errors compare equal when their identifiers match, so a test that scripts two failures
/// can tell them apart:
///
/// ```swift
/// let responder = ScriptedResponder<String, Int>([.failure(TestError("first")), .failure(TestError("second"))])
/// ```
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Creating an error
/// - ``init(_:)``
///
/// ### Identifying an error
/// - ``id``
/// - ``description``
public struct TestError: Error, Hashable, CustomStringConvertible {
    /// The identifier that distinguishes this error from other test errors.
    public let id: String

    /// Creates an error; errors with the same identifier compare equal.
    /// - Parameter id: A label for this failure. The default is an empty identifier, so
    ///   `TestError()` equals every other `TestError()`.
    public init(_ id: String = "") {
        self.id = id
    }

    /// The type name, followed by the identifier when it is not empty.
    public var description: String {
        id.isEmpty ? "TestError" : "TestError(\(id))"
    }
}
