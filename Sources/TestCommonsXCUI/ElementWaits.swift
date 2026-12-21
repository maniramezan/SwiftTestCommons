#if XCUI_AUTOMATION
    import XCTest

    extension XCUIElement {
        /// Waits until this element satisfies `condition`, failing the test when it does not.
        ///
        /// The first look is immediate. Later looks follow after 50 milliseconds, then at growing
        /// pauses of up to a quarter second, and one last look is made at the deadline. A look that
        /// starts before the deadline counts even when a slow query answers after it. Each look
        /// reads the element once, so existence and state share one timeout. The other waits are
        /// shorthand for this one.
        ///
        /// - Parameters:
        ///   - condition: The state to wait for.
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the element, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the condition held in time. A false result has already failed the test.
        @discardableResult
        public func wait(
            for condition: ElementCondition, timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Element", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            if satisfies(condition, within: timeout, answering: prompts, lookFirst: lookFirst) { return true }
            XCTFail(
                "\(unmetMessage(name: name, condition: condition, timeout: timeout))\n\(debugDescription)",
                file: file, line: line)
            return false
        }

        /// Whether this element satisfies `condition` within `timeout`, without failing the test.
        ///
        /// Use it for something that may or may not appear, such as a banner to dismiss when it
        /// shows. It looks as ``wait(for:timeout:answering:lookFirst:named:file:line:)`` does; a
        /// `.zero` timeout looks once.
        ///
        /// - Parameters:
        ///   - condition: The state to look for.
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        /// - Returns: Whether the condition held in time.
        public func satisfies(
            _ condition: ElementCondition, within timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false
        ) -> Bool {
            waitAnswering(prompts, timeout: timeout, lookFirst: lookFirst, defaultApp: nil) { slice in
                poll(timeout: slice) { condition.holds(ElementLook(self)) }
            }
        }

        /// Waits until this element is in the accessibility hierarchy.
        ///
        /// It may still be disabled, covered, or off screen.
        ///
        /// - Parameters:
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the element, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the condition held in time. A false result has already failed the test.
        @discardableResult
        public func waitToExist(
            timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Element", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            wait(
                for: .exists, timeout: timeout, answering: prompts, lookFirst: lookFirst,
                named: name, file: file, line: line)
        }

        /// Waits until this element is not in the accessibility hierarchy.
        ///
        /// An element that was never there passes at the first look, so first wait for it to exist when
        /// its appearance matters.
        ///
        /// - Parameters:
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the element, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the condition held in time. A false result has already failed the test.
        @discardableResult
        public func waitToDisappear(
            timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Element", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            wait(
                for: .absent, timeout: timeout, answering: prompts, lookFirst: lookFirst,
                named: name, file: file, line: line)
        }

        /// Waits until this element exists and is hittable.
        ///
        /// Each look reads the frame before asking for hittability, because an element without geometry
        /// fails the test when asked. Existence, geometry and hittability share the one timeout.
        ///
        /// - Parameters:
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the element, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the condition held in time. A false result has already failed the test.
        @discardableResult
        public func waitToBeHittable(
            timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Element", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            wait(
                for: .hittable, timeout: timeout, answering: prompts, lookFirst: lookFirst,
                named: name, file: file, line: line)
        }

        /// Waits until this element exists and is enabled.
        ///
        /// It may still be covered or off screen.
        ///
        /// - Parameters:
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the element, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the condition held in time. A false result has already failed the test.
        @discardableResult
        public func waitToBeEnabled(
            timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Element", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            wait(
                for: .enabled, timeout: timeout, answering: prompts, lookFirst: lookFirst,
                named: name, file: file, line: line)
        }

        /// Waits until this element exists and is selected.
        ///
        /// Useful for tabs, segments, and rows whose selection follows a tap.
        ///
        /// - Parameters:
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the element, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the condition held in time. A false result has already failed the test.
        @discardableResult
        public func waitToBeSelected(
            timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Element", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            wait(
                for: .selected, timeout: timeout, answering: prompts, lookFirst: lookFirst,
                named: name, file: file, line: line)
        }

        /// Waits until this element exists and has focus.
        ///
        /// Focus is reported for the remote and for keyboard navigation, as on tvOS and macOS. For an iOS
        /// text field being edited, wait for the keyboard instead.
        ///
        /// - Parameters:
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the element, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the condition held in time. A false result has already failed the test.
        @discardableResult
        public func waitToBeFocused(
            timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Element", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            wait(
                for: .focused, timeout: timeout, answering: prompts, lookFirst: lookFirst,
                named: name, file: file, line: line)
        }

        /// Waits until this element exists and its label satisfies `match`.
        ///
        /// A string literal is an exact, case-sensitive match.
        ///
        /// - Parameters:
        ///   - match: How to compare the label, such as `"Ready"` or `.contains("Read")`.
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the element, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the condition held in time. A false result has already failed the test.
        @discardableResult
        public func waitForLabel(
            _ match: TextMatch, timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Element", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            wait(
                for: .label(match), timeout: timeout, answering: prompts, lookFirst: lookFirst,
                named: name, file: file, line: line)
        }

        /// Waits until this element exists and its value satisfies `match`.
        ///
        /// A string literal is an exact, case-sensitive match. The value is what the element reports as
        /// its state, not its label.
        ///
        /// - Parameters:
        ///   - match: How to compare the value, such as `"50%"` or `.differs(from: before)`.
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the element, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the condition held in time. A false result has already failed the test.
        @discardableResult
        public func waitForValue(
            _ match: TextMatch, timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Element", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            wait(
                for: .value(match), timeout: timeout, answering: prompts, lookFirst: lookFirst,
                named: name, file: file, line: line)
        }
    }

    /// The first line of a failed wait's message.
    func unmetMessage(name: String, condition: ElementCondition, timeout: Duration) -> String {
        "\(name) did not satisfy '\(condition)' within \(timeout)."
    }
#endif
