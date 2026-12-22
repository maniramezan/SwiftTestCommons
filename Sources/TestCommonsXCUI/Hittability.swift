#if XCUI_AUTOMATION
    import CoreGraphics
    import XCTest

    extension XCUIElement {
        /// Whether this element is hittable, read without failing the test.
        ///
        /// `isHittable` records a test failure, instead of returning `false`, for an element that is
        /// missing, has no geometry, or lies entirely outside the screen. This reads the frame from
        /// one snapshot first and asks for hittability only when the frame allows it.
        /// - Parameter viewport: The visible area in screen coordinates, such as the window's frame.
        ///   An element that does not overlap it is not hittable. With `nil`, any usable frame counts.
        /// - Returns: Whether the element exists and is hittable.
        public func isSafelyHittable(within viewport: CGRect? = nil) -> Bool {
            let frame = try? snapshot().frame
            guard let viewport else { return isHittableElement(frame: frame) { self.isHittable } }
            return isHittableElement(frame: frame, within: viewport) { self.isHittable }
        }
    }
#endif
