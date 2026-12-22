#if XCUI_AUTOMATION
    import XCTest

    extension XCUIElementQuery {
        /// Returns the element of this query that takes text: its single match, or among several
        /// matches the one text input.
        ///
        /// An identifier can name more than the field itself: a SwiftUI search bar's magnifier image
        /// carries the field's identifier, so that identifier matches two elements. When exactly one
        /// of the matches is a text field, secure text field, search field, or text view, that one is
        /// returned. Any other multiple match returns the query's own element, so typing into it fails
        /// as an ambiguous query does instead of picking one.
        ///
        /// This does not fail the test. When nothing matches in time it returns the query's own
        /// element, and using that fails.
        /// - Parameters:
        ///   - timeout: The nonnegative time to wait for a first match.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        /// - Returns: The element to type into.
        public func textInput(
            timeout: Duration, answering prompts: [SystemPrompt] = [], lookFirst: Bool = false
        ) -> XCUIElement {
            guard firstMatch.satisfies(.exists, within: timeout, answering: prompts, lookFirst: lookFirst) else {
                return element
            }
            let inputs = matching(
                NSPredicate(format: "elementType IN %@", TextInputChoice.elementTypes.map(\.rawValue)))
            return TextInputChoice(matches: count, inputs: { inputs.count }) == .input ? inputs.element : element
        }
    }
#endif
