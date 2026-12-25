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
            var reason: String?
            let met = satisfies(
                condition, within: timeout, answering: prompts, lookFirst: lookFirst, unmetReason: &reason)
            if met { return true }
            let message = unmetMessage(name: name, condition: condition, timeout: timeout, reason: reason)
            XCTFail("\(message)\n\(debugDescription)", file: file, line: line)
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
            var reason: String?
            return satisfies(
                condition, within: timeout, answering: prompts, lookFirst: lookFirst, unmetReason: &reason)
        }

        /// The wait behind the public ones, which also gives the reason the last look found, if any.
        private func satisfies(
            _ condition: ElementCondition, within timeout: Duration, answering prompts: [SystemPrompt],
            lookFirst: Bool, unmetReason: inout String?
        ) -> Bool {
            waitAnswering(prompts, timeout: timeout, lookFirst: lookFirst, defaultApp: condition.app) { slice in
                poll(timeout: slice) {
                    let look = ElementLook(self)
                    let met = condition.holds(look)
                    unmetReason = look.unmetReason
                    return met
                }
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

        /// Waits until this element is visible by its position: part of its frame is inside the app's
        /// frame and inside every container that holds it, up to its window.
        ///
        /// Being covered or not hittable does not matter, so this also works for a plain container
        /// that is never hittable. An element that is missing, has no size, lies off screen, or is
        /// scrolled out of a container is not on screen. The exception to covering is a modal sheet:
        /// XCTest leaves the screen behind it out of the app's snapshot, so elements there are not on
        /// screen. ``ElementCondition/onScreen(in:)`` says how the element is found. Use
        /// ``waitToBeHittable(timeout:answering:lookFirst:named:file:line:)`` before a tap. To ask
        /// without failing, pass ``ElementCondition/onScreen(in:)`` to
        /// ``satisfies(_:within:answering:lookFirst:)``.
        ///
        /// A failure says what the last look found, such as the frames of the element and of the
        /// container that cuts it off.
        ///
        /// Available on iOS, tvOS, visionOS, and watchOS.
        ///
        /// - Parameters:
        ///   - app: The app that shows the element, also searched for `prompts`. With `nil`, the UI
        ///     test target's Target Application.
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the element, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the condition held in time. A false result has already failed the test.
        @available(macOS, unavailable, message: "A Mac app's windows have no one screen frame to be inside.")
        @available(macCatalyst, unavailable, message: "A Mac app's windows have no one screen frame to be inside.")
        @discardableResult
        public func waitToBeOnScreen(
            in app: XCUIApplication? = nil, timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Element", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            wait(
                for: .onScreen(in: app), timeout: timeout, answering: prompts, lookFirst: lookFirst,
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

    /// The start of a failed wait's message: what was not met, then the last look's reason, if any.
    func unmetMessage(
        name: String, condition: ElementCondition, timeout: Duration, reason: String? = nil
    ) -> String {
        let summary = "\(name) did not satisfy '\(condition)' within \(timeout)."
        return reason.map { "\(summary)\n\($0)" } ?? summary
    }
#endif
