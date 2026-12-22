#if XCUI_AUTOMATION
    import XCTest

    /// A known accessibility audit issue to leave out of
    /// ``XCTAssertAccessibilityAudit(of:for:exempting:named:file:line:)``.
    ///
    /// ## Topics
    ///
    /// ### Creating an exemption
    /// - ``init(_:identifier:)``
    ///
    /// ### Inspecting an exemption
    /// - ``types``
    /// - ``identifier``
    public struct AccessibilityAuditExemption: Sendable {
        /// The kinds of issue to leave out.
        public let types: XCUIAccessibilityAuditType

        /// The accessibility identifier of the element to leave out, or `nil` for every element.
        public let identifier: String?

        /// Creates an exemption.
        /// - Parameters:
        ///   - types: The kinds of issue to leave out.
        ///   - identifier: The accessibility identifier of the element to leave out. `nil` leaves the
        ///     issues out for every element, including ones the audit names no element for.
        public init(_ types: XCUIAccessibilityAuditType = .all, identifier: String? = nil) {
            self.types = types
            self.identifier = identifier
        }

        /// Whether an issue of `type` on the element with `identifier` is left out.
        func covers(type: XCUIAccessibilityAuditType, identifier: String?) -> Bool {
            types.contains(type) && (self.identifier == nil || self.identifier == identifier)
        }
    }
#endif
