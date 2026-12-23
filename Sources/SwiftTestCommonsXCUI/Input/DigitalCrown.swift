#if os(watchOS) || os(visionOS)
    import XCTest

    extension XCUIDevice {
        /// Rotates the Digital Crown until `target` is hittable, without failing the test.
        ///
        /// The target is checked before each rotation and after the last.
        ///
        /// Available on watchOS and visionOS.
        /// - Parameters:
        ///   - delta: How far to rotate each time, in full turns. As XCTest defines it, a positive value
        ///     is an upward scrolling gesture and a negative one a downward scrolling gesture.
        ///   - target: The element to reveal.
        ///   - viewport: The visible area, usually the scroll container's frame. A target that does not
        ///     overlap it is not hittable.
        ///   - maxAttempts: The most rotations to make. Zero or less only checks the target.
        /// - Returns: Whether the target is hittable.
        @discardableResult
        public func rotateDigitalCrown(
            by delta: CGFloat, until target: XCUIElement, within viewport: CGRect, maxAttempts: Int
        ) -> Bool {
            stepUntil(maxAttempts: maxAttempts) {
                target.isSafelyHittable(within: viewport)
            } step: {
                self.rotateDigitalCrown(delta: delta)
            }
        }
    }
#endif
