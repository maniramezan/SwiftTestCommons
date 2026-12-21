#if XCUI_GESTURES
    import XCTest

    /// How a scroll moves the content.
    ///
    /// ## Topics
    ///
    /// ### Gestures
    /// - ``drag``
    /// - ``swipe(_:)``
    /// - ``wheel``
    public enum ScrollGesture: Sendable, Equatable {
        /// Short drags that stop without momentum.
        ///
        /// Each covers about two thirds of the visible part of the scroll container that owns the
        /// target, above any keyboard, so nothing is skipped. This is the most dependable choice.
        case drag
        /// Swipes across the receiver at a velocity.
        ///
        /// Fewer steps for long content, but the content keeps moving after a swipe and can carry a
        /// small target past the viewport; pass `.slow` for shorter steps.
        case swipe(XCUIGestureVelocity)
        /// Scroll wheel steps at the receiver.
        ///
        /// Available on macOS, Mac Catalyst, and iOS, where the device must support a pointer.
        @available(visionOS, unavailable, message: "visionOS UI tests have no scroll wheel.")
        @available(watchOS, unavailable, message: "watchOS UI tests have no scroll wheel; rotate the Digital Crown.")
        case wheel
    }
#endif
