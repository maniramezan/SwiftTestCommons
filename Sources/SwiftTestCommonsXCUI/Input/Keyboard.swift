#if XCUI_GESTURES
    import SwiftTestCommons
    import XCTest

    extension XCUIApplication {
        /// Whether a software keyboard is on screen.
        ///
        /// A keyboard element can stay in the accessibility tree after the keyboard hides, so its
        /// existence says nothing: only a keyboard whose frame overlaps the app's frame counts. A
        /// frame without usable geometry reads as not shown;
        /// ``waitForKeyboard(timeout:answering:lookFirst:file:line:)`` and
        /// ``dismissKeyboard(by:timeout:file:line:)`` look again instead.
        ///
        /// Available on iOS, iPadOS, Mac Catalyst, and visionOS.
        @available(macOS, unavailable, message: "macOS has no software keyboard.")
        @available(watchOS, unavailable, message: "watchOS keyboards are not supported.")
        public var isKeyboardShown: Bool {
            keyboardVisibility(appFrame: frame).isShown
        }

        /// Waits until the software keyboard is on screen, failing the test when it is not.
        ///
        /// Use it after focusing a field: a keyboard that is still sliding in reads as off screen. A
        /// simulator that has seen a hardware keyboard can keep the software keyboard minimized, and
        /// then it never shows.
        ///
        /// Available on iOS, iPadOS, Mac Catalyst, and visionOS.
        /// - Parameters:
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the keyboard was on screen in time. A false result has already failed the
        ///   test.
        @available(macOS, unavailable, message: "macOS has no software keyboard.")
        @available(watchOS, unavailable, message: "watchOS keyboards are not supported.")
        @discardableResult
        public func waitForKeyboard(
            timeout: Duration, answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            let isShown = waitForKeyboard(timeout: timeout, answering: prompts, lookFirst: lookFirst) { $0.isShown }
            if isShown { return true }
            XCTFail(
                "The keyboard was not on screen within \(timeout); a simulator that has seen a hardware keyboard can keep it minimized.\n\(keyboards.debugDescription)",
                file: file, line: line)
            return false
        }

        /// Waits until no software keyboard is on screen, failing the test when one stays.
        ///
        /// Waiting for the keyboard element to disappear times out, because it can stay in the
        /// accessibility tree. This judges the keyboard by its frame, as ``isKeyboardShown`` does. It
        /// does not dismiss the keyboard; ``dismissKeyboard(by:timeout:file:line:)`` does both.
        ///
        /// Available on iOS, iPadOS, Mac Catalyst, and visionOS.
        /// - Parameters:
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the keyboard was off screen in time. A false result has already failed the
        ///   test.
        @available(macOS, unavailable, message: "macOS has no software keyboard.")
        @available(watchOS, unavailable, message: "watchOS keyboards are not supported.")
        @discardableResult
        public func waitForKeyboardHidden(
            timeout: Duration, answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            let isHidden = waitForKeyboard(timeout: timeout, answering: prompts, lookFirst: lookFirst) { $0 == .hidden }
            if isHidden { return true }
            XCTFail(
                "The keyboard was still on screen after \(timeout).\n\(keyboards.debugDescription)",
                file: file, line: line)
            return false
        }

        /// Dismisses the software keyboard and waits until it is off screen, failing the test when it
        /// stays.
        ///
        /// Returns at once when no keyboard is on screen, so after focusing a field, first wait for
        /// the keyboard with ``waitForKeyboard(timeout:answering:lookFirst:file:line:)``. Keys are
        /// found among the on-screen keyboard's own keys and tapped at the center of the frame they
        /// were read with, so a key that changes between the look and the tap does not fail the test.
        ///
        /// Available on iOS, iPadOS, Mac Catalyst, and visionOS.
        /// - Parameters:
        ///   - dismissal: How to close the keyboard.
        ///   - timeout: The nonnegative time for the whole call: reading the frames, pressing, and
        ///     waiting for the keyboard to leave.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the keyboard is off screen. A false result has already failed the test.
        @available(macOS, unavailable, message: "macOS has no software keyboard.")
        @available(watchOS, unavailable, message: "watchOS keyboards are not supported.")
        @discardableResult
        public func dismissKeyboard(
            by dismissal: KeyboardDismissal, timeout: Duration, file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            let budget = WaitBudget(timeout)
            var appFrame = frame
            var visibility = KeyboardVisibility.unknown
            _ = poll(timeout: timeout) {
                if !FrameGeometry.isUsable(appFrame) { appFrame = self.frame }
                visibility = self.keyboardVisibility(appFrame: appFrame)
                return visibility != .unknown
            }
            switch visibility {
            case .hidden:
                return true
            case .unknown:
                let unreadable = FrameGeometry.isUsable(appFrame) ? "keyboard's" : "app's"
                XCTFail(
                    "The \(unreadable) frame was not readable within \(timeout).\n\(keyboards.debugDescription)",
                    file: file, line: line)
                return false
            case .shown:
                break
            }
            guard dismissal.press(self, appFrame, file, line) else { return false }
            let gone = poll(timeout: budget.remaining) { self.keyboardVisibility(appFrame: appFrame) == .hidden }
            if gone { return true }
            XCTFail(
                "The keyboard was still on screen \(timeout) after the dismissal began.\n\(keyboards.debugDescription)",
                file: file, line: line)
            return false
        }

        /// Waits until `isMet` accepts what the keyboard's frames say, without failing the test.
        @available(macOS, unavailable, message: "macOS has no software keyboard.")
        @available(watchOS, unavailable, message: "watchOS keyboards are not supported.")
        func waitForKeyboard(
            timeout: Duration, answering prompts: [SystemPrompt], lookFirst: Bool,
            until isMet: (KeyboardVisibility) -> Bool
        ) -> Bool {
            var appFrame = frame
            return waitAnswering(prompts, timeout: timeout, lookFirst: lookFirst, defaultApp: self) { slice in
                poll(timeout: slice) {
                    if !FrameGeometry.isUsable(appFrame) { appFrame = self.frame }
                    return isMet(self.keyboardVisibility(appFrame: appFrame))
                }
            }
        }

        /// Reads the keyboards' frames, for every helper that needs to know where the keyboard is.
        func keyboardVisibility(appFrame: CGRect) -> KeyboardVisibility {
            SwiftTestCommonsXCUI.keyboardVisibility(of: snapshotFrames(of: keyboards), appFrame: appFrame)
        }

        /// The frames of the on-screen keyboard's keys that match `predicate`, in the app's coordinates.
        func keyFrames(matching predicate: NSPredicate, appFrame: CGRect) -> [CGRect] {
            let keys = snapshotFrames(of: keyboards.buttons.matching(predicate))
            guard !keys.isEmpty else { return [] }
            return uprightKeyFrames(keys, of: snapshotFrames(of: keyboards), appFrame: appFrame)
        }

        /// Taps the center of `frame`, given in screen coordinates. A coordinate tap resolves no
        /// element, so it cannot fail on one that changed since it was read.
        func tapCenter(of frame: CGRect, appFrame: CGRect) {
            coordinate(withNormalizedOffset: .zero).withOffset(tapOffset(of: frame, in: appFrame)).tap()
        }
    }
#endif
