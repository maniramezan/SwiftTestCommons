#if canImport(XCTest) && (os(macOS) || os(iOS) || os(visionOS))
    import XCTest

    /// Returns the element of `query` that takes text: its single match, or among several matches
    /// the one text input.
    ///
    /// An identifier can name more than the field itself: a SwiftUI search bar's magnifier image
    /// carries the field's identifier, so the field's own identifier matches two elements. When
    /// exactly one of the matches is a text field, secure text field, search field, or text view,
    /// that one is returned. Any other multiple match returns the query's own element, so typing
    /// into it fails as an ambiguous query does instead of picking one.
    ///
    /// Waits up to `timeout` for a first match; with none it returns the query's own element.
    /// - Parameters:
    ///   - query: The caller's query for the field, such as a lookup by identifier.
    ///   - timeout: How long, in seconds, to wait for the query to match.
    /// - Returns: The element to type into.
    @MainActor
    public func textInput(in query: XCUIElementQuery, timeout: TimeInterval) -> XCUIElement {
        let found = query.firstMatch.waitForExistence(timeout: timeout)
        guard found else { return query.element }
        let inputs = query.matching(NSPredicate(format: "elementType IN %@", textInputTypes.map(\.rawValue)))
        let choice = textInputChoice(matches: query.count, inputs: { inputs.count })
        return choice == .input ? inputs.element : query.element
    }

    /// The element types that take text.
    let textInputTypes: [XCUIElement.ElementType] = [.textField, .secureTextField, .searchField, .textView]

    /// Which element ``textInput(in:timeout:)`` returns.
    enum TextInputChoice: Equatable {
        /// The query's own element: its single match, or an ambiguous query left to fail.
        case query
        /// The one text input among several matches.
        case input
    }

    /// The query's own element for one match, else the text input when exactly one match is one.
    /// `inputs` is only asked when there are several matches.
    func textInputChoice(matches: Int, inputs: () -> Int) -> TextInputChoice {
        guard matches > 1 else { return .query }
        return inputs() == 1 ? .input : .query
    }
#endif
