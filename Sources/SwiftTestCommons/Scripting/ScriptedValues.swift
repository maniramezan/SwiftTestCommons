/// A deterministic sequence of values with an explicit exhaustion policy.
///
/// This is a value type: own it in an actor or a ``TestValueBox`` when callers share it.
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Creating a script
/// - ``init(_:exhaustion:)``
/// - ``append(_:)``
/// - ``ExhaustionPolicy``
///
/// ### Consuming values
/// - ``next()``
/// - ``remainingCount``
/// - ``ScriptExhausted``
public struct ScriptedValues<Value: Sendable>: Sendable {
    private var values: [Value]
    private let exhaustion: ExhaustionPolicy<Value>
    private var index = 0
    private var callCount = 0

    /// Creates a script; an empty script is permitted.
    /// - Parameters:
    ///   - values: Values to consume in order.
    ///   - exhaustion: The behavior after the last value; defaults to failure.
    public init(_ values: [Value], exhaustion: ExhaustionPolicy<Value> = .fail) {
        self.values = values
        self.exhaustion = exhaustion
    }

    /// The number of scripted values that have not been consumed.
    public var remainingCount: Int { values.count - index }

    /// Adds a value to the end of the script.
    ///
    /// A script that already ran out supplies the added value to the next call.
    /// - Parameter value: The value to consume after the ones already scripted.
    public mutating func append(_ value: Value) {
        values.append(value)
    }

    /// Consumes the next value or applies the exhaustion policy.
    /// - Returns: The next value, repeated last value, or fallback.
    /// - Throws: ``ScriptExhausted`` when exhausted without a usable replacement.
    public mutating func next() throws(ScriptExhausted) -> Value {
        defer { callCount += 1 }
        return try next(callIndex: callCount)
    }

    /// Consumes the next value for a caller that numbers its own calls.
    mutating func next(callIndex: Int) throws(ScriptExhausted) -> Value {
        if let value = takeScripted() {
            return value
        }
        switch exhaustion {
        case .fallback(let value):
            return value
        case .repeatLast:
            if let last = values.last { return last }
        case .fail:
            break
        }
        throw ScriptExhausted(scriptedCount: values.count, callIndex: callIndex)
    }

    /// Consumes the next scripted value without applying the exhaustion policy.
    mutating func takeScripted() -> Value? {
        guard index < values.count else {
            return nil
        }
        defer { index += 1 }
        return values[index]
    }
}
