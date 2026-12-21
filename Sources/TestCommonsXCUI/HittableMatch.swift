#if XCUI_AUTOMATION
    import XCTest

    /// How many of a query's elements are hittable, as
    /// ``XCUIAutomation/XCUIElementQuery/hittableMatch()`` finds them.
    ///
    /// ## Topics
    ///
    /// ### Results
    /// - ``none``
    /// - ``unique(_:)``
    /// - ``ambiguous``
    public enum HittableMatch {
        /// No element is hittable.
        case none
        /// Exactly one element is hittable.
        case unique(XCUIElement)
        /// More than one element is hittable.
        case ambiguous
    }
#endif
