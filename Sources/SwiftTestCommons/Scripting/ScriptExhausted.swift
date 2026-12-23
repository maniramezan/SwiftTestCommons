/// A script was asked for more values than it holds, and its policy supplies no replacement.
///
/// Distinct from errors a test scripts or expects, such as ``TestError``, so an unexpected
/// extra call cannot satisfy an expected failure.
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Creating an error
/// - ``init(scriptedCount:callIndex:)``
///
/// ### Reading the failure
/// - ``scriptedCount``
/// - ``callIndex``
/// - ``description``
public struct ScriptExhausted: Error, Hashable, CustomStringConvertible {
    /// The number of values the script held.
    public let scriptedCount: Int
    /// The zero-based index of the call that found the script empty.
    public let callIndex: Int

    /// Creates an error, for fakes that report the same failure as the package's scripts.
    /// - Parameters:
    ///   - scriptedCount: The number of values the script held.
    ///   - callIndex: The zero-based index of the call that found the script empty.
    public init(scriptedCount: Int, callIndex: Int) {
        self.scriptedCount = scriptedCount
        self.callIndex = callIndex
    }

    /// A failure message that includes the call and the length of the script.
    public var description: String {
        "Call at index \(callIndex) found no scripted value; the script held \(scriptedCount)"
    }
}
