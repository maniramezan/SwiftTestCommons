#if XCUI_AUTOMATION
    import XCTest

    extension XCUIElement {
        /// Waits until this element is hittable, then taps it once.
        ///
        /// The test fails, and nothing is tapped, when the element is not hittable in time.
        ///
        /// Unavailable on tvOS, which has no taps; move focus there instead.
        /// - Parameters:
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the element, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the element was tapped. A false result has already failed the test.
        @available(tvOS, unavailable, message: "tvOS has no taps; move focus with the remote instead.")
        @discardableResult
        public func tapWhenHittable(
            timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Element", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            guard
                waitToBeHittable(
                    timeout: timeout, answering: prompts, lookFirst: lookFirst, named: name, file: file, line: line)
            else { return false }
            tap()
            return true
        }
    }
#endif
