#if XCUI_AUTOMATION
    import Foundation
    import XCTest

    /// A state an element can be waited for or asked about.
    ///
    /// Pass a condition to ``XCUIAutomation/XCUIElement/wait(for:timeout:answering:lookFirst:named:file:line:)``
    /// to assert it, or to ``XCUIAutomation/XCUIElement/satisfies(_:within:answering:lookFirst:)`` to ask
    /// without asserting. A look reads the element's attributes from one snapshot, so combining
    /// conditions with ``all(_:)`` costs no extra round trips, and a missing element reads as unmet
    /// instead of recording a test failure.
    ///
    /// Every condition except ``absent``, ``notHittable`` and a ``negated`` one requires the element
    /// to exist. So ``disabled`` is an existing element that is not enabled, while
    /// `ElementCondition.enabled.negated` also holds for an element that is gone.
    ///
    /// ## Topics
    ///
    /// ### Existence
    /// - ``exists``
    /// - ``absent``
    ///
    /// ### Interaction state
    /// - ``enabled``
    /// - ``disabled``
    /// - ``hittable``
    /// - ``notHittable``
    /// - ``selected``
    /// - ``unselected``
    /// - ``focused``
    /// - ``unfocused``
    ///
    /// ### Text
    /// - ``label(_:)``
    /// - ``value(_:)``
    /// - ``title(_:)``
    /// - ``placeholder(_:)``
    ///
    /// ### Kind
    /// - ``elementType(_:)``
    ///
    /// ### Custom and combined conditions
    /// - ``matching(_:_:)``
    /// - ``all(_:)``
    /// - ``any(_:)``
    /// - ``negated``
    ///
    /// ### Describing a condition
    /// - ``description``
    public struct ElementCondition: Sendable, CustomStringConvertible {
        /// A phrase naming the state, such as `is enabled`, used in failure messages.
        public let description: String

        let holds: @MainActor @Sendable (ElementLook) -> Bool

        init(_ description: String, holds: @escaping @MainActor @Sendable (ElementLook) -> Bool) {
            self.description = description
            self.holds = holds
        }

        /// A condition on the attributes of an element that exists.
        private static func attributes(
            _ description: String, _ check: @escaping @MainActor @Sendable (any XCUIElementSnapshot) -> Bool
        ) -> ElementCondition {
            ElementCondition(description) { look in
                guard let snapshot = look.snapshot else { return false }
                return check(snapshot)
            }
        }

        /// The element is in the accessibility hierarchy. It may still be disabled or covered.
        public static let exists = ElementCondition("exists") { $0.exists }

        /// The element is not in the accessibility hierarchy.
        ///
        /// An element that was never there is absent at the first look.
        public static let absent = ElementCondition("is absent") { !$0.exists }

        /// The element exists and is enabled. It may still be covered or off screen.
        public static let enabled = attributes("is enabled") { $0.isEnabled }

        /// The element exists and is not enabled.
        public static let disabled = attributes("is disabled") { !$0.isEnabled }

        /// The element exists, has a usable frame, and is hittable.
        ///
        /// The frame is read from a snapshot before hittability is asked, because asking an
        /// element without geometry for hittability records a test failure instead of answering.
        public static let hittable = ElementCondition("is hittable") { $0.isHittable }

        /// The element is not hittable, because it is covered, off screen, or gone.
        public static let notHittable = ElementCondition("is not hittable") { !$0.isHittable }

        /// The element exists and reports itself selected, as tabs, segments, and rows do.
        public static let selected = attributes("is selected") { $0.isSelected }

        /// The element exists and does not report itself selected.
        public static let unselected = attributes("is unselected") { !$0.isSelected }

        /// The element exists and has focus.
        ///
        /// Focus is reported for the focus engine and keyboard navigation, as on tvOS and macOS.
        /// An iOS text field being edited does not reliably report it; wait for the keyboard there.
        public static let focused = attributes("has focus") { hasFocus($0) }

        /// The element exists and does not have focus.
        public static let unfocused = attributes("lacks focus") { !hasFocus($0) }

        /// The element exists and its label satisfies `match`.
        /// - Parameter match: How the label is compared.
        /// - Returns: The condition.
        public static func label(_ match: TextMatch) -> ElementCondition {
            attributes("label \(match)") { match.matches($0.label) }
        }

        /// The element exists and its value, as text, satisfies `match`.
        ///
        /// A numeric value is compared by its decimal text. A text field, secure field, search field,
        /// or text view without a value reads as empty text, because the snapshot of an empty field
        /// carries none. Any other element without a value never matches.
        /// - Parameter match: How the value is compared.
        /// - Returns: The condition.
        public static func value(_ match: TextMatch) -> ElementCondition {
            attributes("value \(match)") { match.matches(snapshotText($0)) }
        }

        /// The element exists and its title satisfies `match`.
        /// - Parameter match: How the title is compared.
        /// - Returns: The condition.
        public static func title(_ match: TextMatch) -> ElementCondition {
            attributes("title \(match)") { match.matches($0.title) }
        }

        /// The element exists and its placeholder satisfies `match`.
        /// - Parameter match: How the placeholder is compared.
        /// - Returns: The condition.
        public static func placeholder(_ match: TextMatch) -> ElementCondition {
            attributes("placeholder \(match)") { match.matches($0.placeholderValue) }
        }

        /// The element exists and is of `type`, such as a button that becomes a progress indicator.
        /// - Parameter type: The expected element type.
        /// - Returns: The condition.
        public static func elementType(_ type: XCUIElement.ElementType) -> ElementCondition {
            attributes("is of element type \(type.rawValue)") { $0.elementType == type }
        }

        /// The element exists and `predicate` accepts its snapshot.
        ///
        /// Use it for a state no built-in condition names, such as a child count or a frame.
        /// - Parameters:
        ///   - description: A phrase naming the state, such as `shows three badges`, for failure messages.
        ///   - predicate: Reads the element's snapshot, which includes its descendants, and returns
        ///     whether the state holds. It runs on the main actor at every look and must not assert.
        /// - Returns: The condition.
        public static func matching(
            _ description: String,
            _ predicate: @escaping @MainActor @Sendable (any XCUIElementSnapshot) -> Bool
        ) -> ElementCondition {
            attributes(description, predicate)
        }

        /// Every one of `conditions` holds at the same look.
        ///
        /// With no conditions it always holds.
        /// - Parameter conditions: The conditions to combine.
        /// - Returns: The condition.
        public static func all(_ conditions: [ElementCondition]) -> ElementCondition {
            ElementCondition(combinedDescription(conditions, joiner: "and", empty: "is anything")) { look in
                conditions.allSatisfy { $0.holds(look) }
            }
        }

        /// At least one of `conditions` holds.
        ///
        /// With no conditions it never holds.
        /// - Parameter conditions: The conditions to choose from.
        /// - Returns: The condition.
        public static func any(_ conditions: [ElementCondition]) -> ElementCondition {
            ElementCondition(combinedDescription(conditions, joiner: "or", empty: "is nothing")) { look in
                conditions.contains { $0.holds(look) }
            }
        }

        /// The opposite of this condition, which also holds while the element is missing.
        public var negated: ElementCondition {
            let holds = holds
            return ElementCondition("not (\(description))") { !holds($0) }
        }

        private static func combinedDescription(
            _ conditions: [ElementCondition], joiner: String, empty: String
        ) -> String {
            switch conditions.count {
            case 0: empty
            case 1: conditions[0].description
            default: conditions.map { "(\($0.description))" }.joined(separator: " \(joiner) ")
            }
        }
    }

    extension ElementCondition {
        /// The query counterpart of ``selected``, for counting matches in one round trip.
        static var selectedPredicate: NSPredicate { NSPredicate(format: "isSelected == true") }
    }

    /// An element's value as text: a string as it is, a number by its decimal text, else nil.
    func textValue(_ value: Any?) -> String? {
        switch value {
        case let text as String: text
        case let number as NSNumber: number.stringValue
        default: nil
        }
    }

    /// The value of a snapshot as text, where an empty text input may carry no value at all.
    @MainActor
    func snapshotText(_ snapshot: any XCUIElementSnapshot) -> String? {
        if let text = textValue(snapshot.value) { return text }
        switch snapshot.elementType {
        case .textField, .secureTextField, .searchField, .textView: return ""
        default: return nil
        }
    }

    /// Whether a snapshot reports focus.
    ///
    /// The `hasFocus` attribute is not declared for macOS, where the snapshot's dictionary carries it.
    @MainActor
    func hasFocus(_ snapshot: any XCUIElementSnapshot) -> Bool {
        #if os(macOS)
            (snapshot.dictionaryRepresentation[.hasFocus] as? Bool) ?? false
        #else
            snapshot.hasFocus
        #endif
    }
#endif
