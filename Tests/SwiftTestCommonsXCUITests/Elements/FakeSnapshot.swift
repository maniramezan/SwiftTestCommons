#if XCUI_AUTOMATION
    import XCTest

    @testable import SwiftTestCommonsXCUI

    /// A snapshot with settable attributes, standing in for one read from an app.
    @MainActor
    final class FakeSnapshot: NSObject, XCUIElementSnapshot {
        var identifier = ""
        var frame = CGRect(x: 0, y: 0, width: 80, height: 44)
        var value: Any?
        var title = ""
        var label = ""
        var elementType = XCUIElement.ElementType.button
        var isEnabled = true
        var horizontalSizeClass = XCUIElement.SizeClass.unspecified
        var verticalSizeClass = XCUIElement.SizeClass.unspecified
        var placeholderValue: String?
        var isSelected = false
        var hasFocus = false
        var children: [any XCUIElementSnapshot] = []
        var dictionaryRepresentation: [XCUIElement.AttributeName: Any] { [.hasFocus: hasFocus] }

        init(_ configure: (FakeSnapshot) -> Void = { _ in }) {
            super.init()
            configure(self)
        }
    }

    extension ElementLook {
        /// A look at an element with `snapshot`, or at a missing one.
        convenience init(_ snapshot: FakeSnapshot?, isHittable: Bool = true) {
            self.init(exists: { snapshot != nil }, snapshot: { snapshot }, isHittable: { isHittable })
        }
    }
#endif
