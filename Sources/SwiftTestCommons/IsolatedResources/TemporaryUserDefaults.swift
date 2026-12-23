import Foundation

/// A preferences suite owned by one test.
///
/// Pass ``defaults`` to the code under test instead of mutating `UserDefaults.standard`. Prefer
/// ``withTemporaryUserDefaults(values:_:)``, which clears the suite for you. Create a value
/// directly when its lifetime does not fit one scope, and end it with ``remove()``.
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Creating a suite
/// - ``init(values:)``
/// - ``init(suiteName:values:)``
/// - ``CreationError``
///
/// ### Using the suite
/// - ``defaults``
/// - ``suiteName``
///
/// ### Removing the suite
/// - ``remove()``
public struct TemporaryUserDefaults {
    /// The suite identifier, usable to reopen these preferences in another instance.
    public let suiteName: String
    /// The preferences instance to inject into the code under test.
    ///
    /// This instance uses the normal `UserDefaults` search domains. Isolation
    /// applies to writes in its persistent suite, not to global or registered defaults.
    public let defaults: UserDefaults

    /// A reason an isolated preferences suite could not be created.
    ///
    /// ## Topics
    ///
    /// ### Suite errors
    /// - ``unavailableSuite(_:)``
    /// - ``unsupportedValue(key:)``
    public enum CreationError: Error, Hashable {
        /// Foundation could not open a suite with the associated name.
        case unavailableSuite(String)
        /// The seed value for the associated key is not a property-list value.
        case unsupportedValue(key: String)
    }

    /// Creates a uniquely named suite that starts with the supplied values.
    ///
    /// Copies share the suite and preferences instance. Call ``remove()``
    /// explicitly when finished; deinitialization does not clear the suite.
    /// - Parameter values: Property-list values to store first, such as strings, numbers, dates,
    ///   data, and arrays or dictionaries of them.
    /// - Throws: ``CreationError`` if the suite is unavailable or a value cannot be stored.
    public init(values: [String: any Sendable] = [:]) throws(CreationError) {
        // A new UUID names a suite nobody wrote to, so there is nothing to clear.
        try self.init(opening: "SwiftTestCommons.\(UUID().uuidString)", clearing: false, values: values)
    }

    /// Creates a suite with a fixed name, erasing whatever it held before.
    ///
    /// Use a fixed name only when the code under test opens the suite by name. Tests that share
    /// a name must not run in parallel.
    /// - Parameters:
    ///   - suiteName: The suite to take over. Its persisted values are removed first, so never
    ///     pass a suite whose contents matter.
    ///   - values: Property-list values to store first.
    /// - Throws: ``CreationError`` if the suite is unavailable or a value cannot be stored.
    public init(suiteName: String, values: [String: any Sendable] = [:]) throws(CreationError) {
        try self.init(opening: suiteName, clearing: true, values: values)
    }

    private init(opening suiteName: String, clearing: Bool, values: [String: any Sendable]) throws(CreationError) {
        // Storing an unsupported value would raise an exception that Swift cannot catch.
        for (key, value) in values.sorted(by: { $0.key < $1.key })
        where !PropertyListSerialization.propertyList([key: value], isValidFor: .binary) {
            throw CreationError.unsupportedValue(key: key)
        }
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            throw CreationError.unavailableSuite(suiteName)
        }
        self.suiteName = suiteName
        self.defaults = defaults
        if clearing { remove() }
        for (key, value) in values { defaults.set(value, forKey: key) }
    }

    /// Removes persisted values from this suite only. Safe to call repeatedly.
    ///
    /// Other suites and `UserDefaults.standard` are unaffected. Registered defaults
    /// are not removed, and later writes to ``defaults`` can populate the suite again.
    public func remove() {
        defaults.removePersistentDomain(forName: suiteName)
    }
}
