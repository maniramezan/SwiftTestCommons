#if XCUI_AUTOMATION
    import XCTest

    extension XCUIElement {
        /// Waits until one of `elements` satisfies `condition`, failing the test when none does.
        ///
        /// Use it when an action can lead to more than one screen. Elements are checked in order at
        /// every look, and the first that satisfies the condition is returned.
        ///
        /// - Parameters:
        ///   - elements: The candidates, in order of preference.
        ///   - condition: The state one of them should reach.
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the group, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: The first element that satisfied the condition, or `nil` when none did in time,
        ///   which has already failed the test.
        @discardableResult
        public static func waitForAny(
            _ elements: [XCUIElement], toBe condition: ElementCondition, timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Any element", file: StaticString = #filePath, line: UInt = #line
        ) -> XCUIElement? {
            var found: XCUIElement?
            _ = waitAnswering(prompts, timeout: timeout, lookFirst: lookFirst, defaultApp: condition.app) { slice in
                poll(timeout: slice) {
                    found = elements.first { condition.holds(ElementLook($0)) }
                    return found != nil
                }
            }
            if let found { return found }
            let descriptions = elements.map(\.debugDescription).joined(separator: "\n")
            XCTFail(
                "\(unmetMessage(name: name, condition: condition, timeout: timeout))\n\(descriptions)",
                file: file, line: line)
            return nil
        }
    }
#endif
