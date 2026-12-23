#if XCUI_AUTOMATION && !os(watchOS)
    import XCTest

    #if os(iOS)
        import UIKit
    #endif

    extension XCUIDevice {
        /// Runs `body` with the device in light or dark appearance, then restores it.
        ///
        /// The appearance belongs to the device, not the app, so a test that leaves it changed affects
        /// the ones after it. This restores it even when `body` throws. A test failure that stops the
        /// test, with `continueAfterFailure` off, skips the restoring.
        ///
        /// A newly created simulator can report the change while its apps stay as they were. Change
        /// its appearance once while it is booted, with `xcrun simctl ui <device> appearance dark`,
        /// then again with `light`.
        ///
        /// Unavailable on watchOS.
        /// - Parameters:
        ///   - appearance: The appearance to use, such as `.dark`.
        ///   - body: The work to do meanwhile.
        /// - Returns: What `body` returns.
        /// - Throws: What `body` throws, after the device is restored.
        public func withAppearance<Result>(
            _ appearance: XCUIDevice.Appearance, _ body: @MainActor () throws -> Result
        ) rethrows -> Result {
            let previous = self.appearance
            defer { self.appearance = previous }
            self.appearance = appearance
            return try body()
        }

        /// Runs `body` with the device in light or dark appearance, then restores it, for asynchronous work.
        ///
        /// The appearance belongs to the device, not the app, so a test that leaves it changed affects
        /// the ones after it. This restores it even when `body` throws. A test failure that stops the
        /// test, with `continueAfterFailure` off, skips the restoring.
        ///
        /// A newly created simulator can report the change while its apps stay as they were. Change
        /// its appearance once while it is booted, with `xcrun simctl ui <device> appearance dark`,
        /// then again with `light`.
        ///
        /// Unavailable on watchOS.
        /// - Parameters:
        ///   - appearance: The appearance to use, such as `.dark`.
        ///   - body: The work to do meanwhile.
        /// - Returns: What `body` returns.
        /// - Throws: What `body` throws, after the device is restored.
        public func withAppearance<Result>(
            _ appearance: XCUIDevice.Appearance, _ body: @MainActor () async throws -> Result
        ) async rethrows -> Result {
            let previous = self.appearance
            defer { self.appearance = previous }
            self.appearance = appearance
            return try await body()
        }

        #if os(iOS)
            /// Runs `body` with the device turned to `orientation`, then restores it.
            ///
            /// The orientation belongs to the device, not the app. This restores it even when `body` throws,
            /// to portrait when the device did not know its orientation. A test failure that stops the test,
            /// with `continueAfterFailure` off, skips the restoring.
            ///
            /// Available on iOS and iPadOS.
            /// - Parameters:
            ///   - orientation: The orientation to turn to, such as `.landscapeLeft`.
            ///   - body: The work to do meanwhile.
            /// - Returns: What `body` returns.
            /// - Throws: What `body` throws, after the device is restored.
            @available(macCatalyst, unavailable, message: "A Mac has no orientation.")
            public func withOrientation<Result>(
                _ orientation: UIDeviceOrientation, _ body: @MainActor () throws -> Result
            ) rethrows -> Result {
                let previous = restorableOrientation(self.orientation)
                defer { self.orientation = previous }
                self.orientation = orientation
                return try body()
            }

            /// Runs `body` with the device turned to `orientation`, then restores it, for asynchronous work.
            ///
            /// The orientation belongs to the device, not the app. This restores it even when `body` throws,
            /// to portrait when the device did not know its orientation. A test failure that stops the test,
            /// with `continueAfterFailure` off, skips the restoring.
            ///
            /// Available on iOS and iPadOS.
            /// - Parameters:
            ///   - orientation: The orientation to turn to, such as `.landscapeLeft`.
            ///   - body: The work to do meanwhile.
            /// - Returns: What `body` returns.
            /// - Throws: What `body` throws, after the device is restored.
            @available(macCatalyst, unavailable, message: "A Mac has no orientation.")
            public func withOrientation<Result>(
                _ orientation: UIDeviceOrientation, _ body: @MainActor () async throws -> Result
            ) async rethrows -> Result {
                let previous = restorableOrientation(self.orientation)
                defer { self.orientation = previous }
                self.orientation = orientation
                return try await body()
            }
        #endif
    }

    #if os(iOS)
        /// The orientation to restore: portrait stands in for one the device did not know.
        func restorableOrientation(_ orientation: UIDeviceOrientation) -> UIDeviceOrientation {
            orientation == .unknown ? .portrait : orientation
        }
    #endif
#endif
