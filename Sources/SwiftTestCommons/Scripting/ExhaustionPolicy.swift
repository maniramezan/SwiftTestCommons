/// What a script does when it is asked for more than it was given.
///
/// ``ScriptedValues``, ``ScriptedResponder``, and ``StubbedURLSession`` share this policy, so
/// an unexpected extra call behaves the same way wherever a test scripts a dependency.
///
/// ```swift
/// let responder = ScriptedResponder<String, Int>([.failure(TestError())], exhaustion: .returning(42))
/// ```
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Policies
/// - ``fail``
/// - ``repeatLast``
/// - ``fallback(_:)``
///
/// ### Fallbacks for scripted results
/// - ``returning(_:)``
/// - ``throwing(_:)``
public enum ExhaustionPolicy<Value: Sendable>: Sendable {
    /// Fail the call with ``ScriptExhausted``.
    case fail
    /// Repeat the last scripted value; an empty script fails with ``ScriptExhausted``.
    case repeatLast
    /// Answer with the supplied value.
    case fallback(Value)

    /// Answers every call after the script with a successful response.
    ///
    /// Shorthand for `.fallback(.success(response))` when the script holds results.
    /// - Parameter response: The response to return.
    /// - Returns: The policy.
    public static func returning<Response>(_ response: Response) -> Self
    where Value == Result<Response, any Error> {
        .fallback(.success(response))
    }

    /// Fails every call after the script with an error the test chooses.
    ///
    /// Shorthand for `.fallback(.failure(error))` when the script holds results.
    /// - Parameter error: The error to throw.
    /// - Returns: The policy.
    public static func throwing<Response>(_ error: any Error) -> Self
    where Value == Result<Response, any Error> {
        .fallback(.failure(error))
    }
}
