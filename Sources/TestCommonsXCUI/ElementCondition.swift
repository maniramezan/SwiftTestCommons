#if canImport(XCTest) && (os(macOS) || os(iOS) || os(tvOS) || os(visionOS))
    import TestCommons
    import XCTest

    enum ElementCondition {
        case exists
        case enabled
        case hittable
        case selected
        case focused
        case absent
        case label(String)
        case labelContaining(String)
        case value(String)
        case valueContaining(String)
        case emptyValue(placeholder: String?)

        var predicate: NSPredicate {
            switch self {
            case .hittable:
                NSPredicate { object, _ in
                    guard let element = object as? XCUIElement else { return false }
                    return MainActor.assumeIsolated { element.isHittableWithFrame }
                }
            case .selected:
                NSPredicate(format: "exists == true AND isSelected == true")
            case .focused:
                NSPredicate(format: "exists == true AND hasFocus == true")
            case .exists:
                NSPredicate(format: "exists == true")
            case .absent:
                NSPredicate(format: "exists == false")
            case .label(let value):
                NSPredicate(format: "exists == true AND label == %@", value)
            case .labelContaining(let value):
                NSPredicate(format: "exists == true AND label CONTAINS %@", value)
            case .enabled:
                NSPredicate(format: "exists == true AND isEnabled == true")
            case .value(let value):
                NSPredicate(format: "exists == true AND value == %@", value)
            case .valueContaining(let value):
                NSPredicate(format: "exists == true AND value CONTAINS %@", value)
            case .emptyValue(let placeholder):
                // Cleared fields commonly report their placeholder as their value.
                NSPredicate(format: "exists == true AND (value == '' OR value == %@)", placeholder ?? "")
            }
        }

        var description: String {
            switch self {
            case .exists: "exist"
            case .enabled: "exist and become enabled"
            case .hittable: "exist and become hittable"
            case .selected: "exist and become selected"
            case .focused: "exist and gain focus"
            case .absent: "disappear"
            case .label(let value): "exist with label equal to '\(value)'"
            case .labelContaining(let value): "exist with label containing '\(value)'"
            case .value(let value): "exist with value equal to '\(value)'"
            case .valueContaining(let value): "exist with value containing '\(value)'"
            case .emptyValue: "exist with an empty value"
            }
        }

        /// Matches a query whose `count` equals `count`.
        static func queryCount(_ count: Int) -> NSPredicate {
            NSPredicate(format: "count == %d", count)
        }
    }
    extension XCUIElement {
        /// Whether this element exists, has a usable frame, and is hittable.
        ///
        /// A snapshot can come back without geometry, every frame null up to the window, as seen
        /// on an iOS 26 simulator, and asking such an element for hittability records a test
        /// failure instead of returning false. So the frame is read from one snapshot first; a
        /// snapshot of a missing element throws instead of failing the test.
        @MainActor
        var isHittableWithFrame: Bool {
            ElementCondition.isHittable(frame: try? snapshot().frame) { isHittable }
        }
    }

    extension ElementCondition {
        /// Whether an element with `frame`, nil when it is missing, is hittable. `isHittable` is
        /// asked only when ``FrameGeometry/isUsable(_:)`` accepts the frame.
        static func isHittable(frame: CGRect?, isHittable: () -> Bool) -> Bool {
            guard let frame, FrameGeometry.isUsable(frame) else { return false }
            return isHittable()
        }
    }
#endif
