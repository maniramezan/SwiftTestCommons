#if os(tvOS)
    import XCTest

    extension XCUIRemote {
        /// Presses `button` until `element` has focus, without failing the test.
        ///
        /// Focus is checked before each press and for up to a second after the last. This is the tvOS counterpart of scrolling to an element.
        ///
        /// Available on tvOS only.
        /// - Parameters:
        ///   - element: The element that should get focus.
        ///   - button: The direction to press, such as `.down`.
        ///   - maxPresses: The most presses to make. Zero or less only checks focus.
        /// - Returns: Whether the element has focus.
        @discardableResult
        public func moveFocus(
            to element: XCUIElement, pressing button: XCUIRemote.Button, maxPresses: Int
        ) -> Bool {
            let moved = stepUntil(maxAttempts: maxPresses) {
                element.satisfies(.focused, within: .zero)
            } step: {
                self.press(button)
            }
            return moved || element.satisfies(.focused, within: WaitTuning.controlSettleWait)
        }
    }
#endif
