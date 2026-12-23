#if XCUI_AUTOMATION
    import Foundation

    /// How a label, value, title, or placeholder is compared with expected text.
    ///
    /// A string literal is an exact, case-sensitive match, so `"Ready"` and `.equals("Ready")` are
    /// the same. Text that is missing never matches, not even ``differs(from:)``. An empty string
    /// passed to ``contains(_:caseInsensitive:)``, ``hasPrefix(_:caseInsensitive:)`` or
    /// ``hasSuffix(_:caseInsensitive:)`` never matches either.
    ///
    /// ```swift
    /// status.wait(for: .label("Ready"), timeout: .seconds(5))
    /// status.wait(for: .label(.contains("ready", caseInsensitive: true)), timeout: .seconds(5))
    /// ```
    ///
    /// ## Topics
    ///
    /// ### Comparing text
    /// - ``equals(_:caseInsensitive:)``
    /// - ``contains(_:caseInsensitive:)``
    /// - ``hasPrefix(_:caseInsensitive:)``
    /// - ``hasSuffix(_:caseInsensitive:)``
    /// - ``regex(_:caseInsensitive:)``
    ///
    /// ### Comparing with a known state
    /// - ``empty(placeholder:)``
    /// - ``differs(from:)``
    ///
    /// ### Evaluating a match
    /// - ``matches(_:)``
    /// - ``description``
    ///
    /// ### Writing a match as a literal
    /// - ``init(stringLiteral:)``
    ///
    /// ### Errors
    /// - ``InvalidPattern``
    public struct TextMatch: Sendable, Hashable, CustomStringConvertible, ExpressibleByStringInterpolation {
        /// A regular expression that could not be compiled.
        ///
        /// ## Topics
        ///
        /// ### Inspecting the failure
        /// - ``pattern``
        /// - ``reason``
        public struct InvalidPattern: Error, Sendable, Equatable {
            /// The pattern that was rejected.
            public let pattern: String
            /// Why the pattern was rejected.
            public let reason: String
        }

        enum Comparison: Sendable, Hashable {
            case equals
            case contains
            case hasPrefix
            case hasSuffix
            case matchesPattern
            case differs
            case isEmpty
        }

        let comparison: Comparison
        let text: String
        let caseInsensitive: Bool

        /// Matches text equal to `text`.
        /// - Parameters:
        ///   - text: The whole expected text.
        ///   - caseInsensitive: Whether letter case is ignored.
        /// - Returns: The match.
        public static func equals(_ text: String, caseInsensitive: Bool = false) -> TextMatch {
            TextMatch(comparison: .equals, text: text, caseInsensitive: caseInsensitive)
        }

        /// Matches text that contains `text`.
        /// - Parameters:
        ///   - text: The nonempty literal substring to find.
        ///   - caseInsensitive: Whether letter case is ignored.
        /// - Returns: The match.
        public static func contains(_ text: String, caseInsensitive: Bool = false) -> TextMatch {
            TextMatch(comparison: .contains, text: text, caseInsensitive: caseInsensitive)
        }

        /// Matches text that begins with `text`.
        /// - Parameters:
        ///   - text: The nonempty literal beginning.
        ///   - caseInsensitive: Whether letter case is ignored.
        /// - Returns: The match.
        public static func hasPrefix(_ text: String, caseInsensitive: Bool = false) -> TextMatch {
            TextMatch(comparison: .hasPrefix, text: text, caseInsensitive: caseInsensitive)
        }

        /// Matches text that ends with `text`.
        /// - Parameters:
        ///   - text: The nonempty literal ending.
        ///   - caseInsensitive: Whether letter case is ignored.
        /// - Returns: The match.
        public static func hasSuffix(_ text: String, caseInsensitive: Bool = false) -> TextMatch {
            TextMatch(comparison: .hasSuffix, text: text, caseInsensitive: caseInsensitive)
        }

        /// Matches text that a regular expression matches from its first character to its last.
        ///
        /// The pattern uses ICU syntax, as `NSRegularExpression` does. It must match the whole
        /// text, so write `.*\d+ items.*` to find a part of it.
        /// - Parameters:
        ///   - pattern: The regular expression.
        ///   - caseInsensitive: Whether letter case is ignored.
        /// - Returns: The match.
        /// - Throws: ``InvalidPattern`` when `pattern` is not a valid regular expression.
        public static func regex(
            _ pattern: String, caseInsensitive: Bool = false
        ) throws(InvalidPattern) -> TextMatch {
            do {
                _ = try NSRegularExpression(pattern: pattern)
            } catch {
                throw InvalidPattern(pattern: pattern, reason: error.localizedDescription)
            }
            return TextMatch(comparison: .matchesPattern, text: pattern, caseInsensitive: caseInsensitive)
        }

        /// Matches empty text, or text equal to a field's placeholder.
        ///
        /// A cleared text field may report its placeholder, or no value, which
        /// ``ElementCondition/value(_:)`` reads as empty text.
        /// - Parameter placeholder: The field's placeholder, which also counts as empty.
        /// - Returns: The match.
        public static func empty(placeholder: String? = nil) -> TextMatch {
            TextMatch(comparison: .isEmpty, text: placeholder ?? "", caseInsensitive: false)
        }

        /// Matches any text other than `text`, for waiting until a value changes.
        /// - Parameter text: The text to move away from, compared case-sensitively.
        /// - Returns: The match.
        public static func differs(from text: String) -> TextMatch {
            TextMatch(comparison: .differs, text: text, caseInsensitive: false)
        }

        /// Creates an exact, case-sensitive match from a string literal.
        /// - Parameter value: The whole expected text.
        public init(stringLiteral value: String) {
            self.init(comparison: .equals, text: value, caseInsensitive: false)
        }

        init(comparison: Comparison, text: String, caseInsensitive: Bool) {
            self.comparison = comparison
            self.text = text
            self.caseInsensitive = caseInsensitive
        }

        /// Whether `text` satisfies this match.
        /// - Parameter text: The text an element reports, or `nil` when it reports none.
        /// - Returns: `true` when `text` is present and matches.
        public func matches(_ text: String?) -> Bool {
            guard let text else { return false }
            return predicate(forKey: "self").evaluate(with: text)
        }

        /// A phrase naming the comparison, such as `equals "Ready"`, for failure messages.
        public var description: String {
            let suffix = caseInsensitive ? " (ignoring case)" : ""
            switch comparison {
            case .equals: return "equals \"\(text)\"\(suffix)"
            case .contains: return "contains \"\(text)\"\(suffix)"
            case .hasPrefix: return "begins with \"\(text)\"\(suffix)"
            case .hasSuffix: return "ends with \"\(text)\"\(suffix)"
            case .matchesPattern: return "matches /\(text)/\(suffix)"
            case .differs: return "differs from \"\(text)\""
            case .isEmpty: return text.isEmpty ? "is empty" : "is empty or \"\(text)\""
            }
        }

        /// This match as a predicate on the string stored under `key`, for element queries.
        ///
        /// ``matches(_:)`` evaluates the same predicate, so a query and a snapshot read agree.
        func predicate(forKey key: String) -> NSPredicate {
            let modifier = caseInsensitive ? "[c]" : ""
            switch comparison {
            case .equals: return NSPredicate(format: "%K ==\(modifier) %@", key, text)
            case .contains: return NSPredicate(format: "%K CONTAINS\(modifier) %@", key, text)
            case .hasPrefix: return NSPredicate(format: "%K BEGINSWITH\(modifier) %@", key, text)
            case .hasSuffix: return NSPredicate(format: "%K ENDSWITH\(modifier) %@", key, text)
            case .matchesPattern: return NSPredicate(format: "%K MATCHES\(modifier) %@", key, text)
            case .differs: return NSPredicate(format: "%K != %@", key, text)
            case .isEmpty: return NSPredicate(format: "%K == '' OR %K == %@", key, key, text)
            }
        }
    }
#endif
