#if XCUI_AUTOMATION
    import XCTest

    /// Which element a query's text input lookup returns.
    enum TextInputChoice: Equatable {
        /// The query's own element: its single match, or an ambiguous query left to fail.
        case query
        /// The one text input among several matches.
        case input

        /// The element types that take text.
        static let elementTypes: [XCUIElement.ElementType] = [.textField, .secureTextField, .searchField, .textView]

        /// The query's own element for one match, else the text input when exactly one match is one.
        /// `inputs` is only asked when there are several matches.
        init(matches: Int, inputs: () -> Int) {
            self = matches > 1 && inputs() == 1 ? .input : .query
        }
    }
#endif
