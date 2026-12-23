#if XCUI_AUTOMATION
    import XCTest

    extension XCUIElement {
        /// Turns this switch, toggle, or checkbox on or off and waits for it to report the state,
        /// failing the test when it does not.
        ///
        /// A control already in the state is left alone. A SwiftUI toggle in a form spans the whole
        /// row, and a tap at the row's center lands on its label, so the switch inside is tapped when
        /// there is one. A tap that changes nothing within a second is made again until the timeout.
        ///
        /// Unavailable on tvOS, which has no taps.
        /// - Parameters:
        ///   - isOn: The state to reach.
        ///   - timeout: The nonnegative time for the whole call.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the switch, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the switch reported the state in time. A false result has already failed the
        ///   test.
        @available(tvOS, unavailable, message: "tvOS has no taps; move focus with the remote instead.")
        @discardableResult
        public func setSwitch(
            on isOn: Bool, timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Switch", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            let budget = WaitBudget(timeout)
            guard
                waitToBeHittable(
                    timeout: timeout, answering: prompts, lookFirst: lookFirst, named: name, file: file, line: line)
            else { return false }
            let inner = switches.firstMatch
            let control = inner.exists ? inner : self
            let state = ElementCondition.matching(isOn ? "is on" : "is off") { switchState(of: $0.value) == isOn }
            let met = adjustUntilMet(budget: budget) {
                self.satisfies(state, within: $0)
            } adjust: {
                control.tap()
            }
            if met { return true }
            XCTFail(
                "\(unmetMessage(name: name, condition: state, timeout: timeout))\n\(debugDescription)",
                file: file, line: line)
            return false
        }

        /// Moves this slider until its indicator is near `position`, failing the test when it does not
        /// get there.
        ///
        /// XCTest's own adjustment is a best effort, so this reads the position back and adjusts again
        /// while it is out of tolerance.
        ///
        /// Unavailable on tvOS, which has no sliders.
        /// - Parameters:
        ///   - position: The place to reach, from 0 for the minimum to 1 for the maximum.
        ///   - tolerance: The largest accepted distance from `position`, on the same scale. A slider
        ///     with steps needs at least half a step.
        ///   - timeout: The nonnegative time for the whole call.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the slider, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the slider was within tolerance in time. A false result has already failed the
        ///   test.
        /// - Precondition: `position` lies in `0...1`, and `tolerance` is not negative.
        @available(tvOS, unavailable, message: "tvOS has no sliders.")
        @discardableResult
        public func adjustSlider(
            toNormalizedPosition position: CGFloat, tolerance: CGFloat = 0.05, timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Slider", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            precondition((0...1).contains(position), "The slider position must lie between 0 and 1.")
            precondition(tolerance >= 0, "The tolerance must not be negative.")
            let budget = WaitBudget(timeout)
            guard
                waitToBeHittable(
                    timeout: timeout, answering: prompts, lookFirst: lookFirst, named: name, file: file, line: line)
            else { return false }
            let met = adjustUntilMet(budget: budget) { slice in
                poll(timeout: slice) { abs(self.normalizedSliderPosition - position) <= tolerance }
            } adjust: {
                self.adjust(toNormalizedSliderPosition: position)
            }
            if met { return true }
            XCTFail(
                "\(name) did not come within \(tolerance) of position \(position) in \(timeout); it is at \(normalizedSliderPosition).\n\(debugDescription)",
                file: file, line: line)
            return false
        }

        #if os(iOS)
            /// Turns this picker wheel to `value` and waits for it to report it, failing the test when it
            /// does not.
            ///
            /// XCTest itself fails the test when the wheel has no such value.
            ///
            /// Available on iOS, iPadOS, and Mac Catalyst.
            /// - Parameters:
            ///   - value: The wheel value to select, exactly as the wheel reports it.
            ///   - timeout: The nonnegative time for the whole call.
            ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
            ///     Answering one restarts the timeout, once.
            ///   - lookFirst: Whether to answer a prompt already up before the first look.
            ///   - name: A name for the wheel, used in the failure message.
            ///   - file: The file to report a failure in. Defaults to the caller's.
            ///   - line: The line to report a failure at. Defaults to the caller's.
            /// - Returns: Whether the wheel reported the value in time. A false result has already failed
            ///   the test.
            @discardableResult
            public func selectPickerWheelValue(
                _ value: String, timeout: Duration,
                answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
                named name: String = "Picker wheel", file: StaticString = #filePath, line: UInt = #line
            ) -> Bool {
                let budget = WaitBudget(timeout)
                guard
                    waitToBeHittable(
                        timeout: timeout, answering: prompts, lookFirst: lookFirst, named: name, file: file, line: line)
                else { return false }
                let selected = ElementCondition.value(.equals(value))
                let met = adjustUntilMet(budget: budget) {
                    self.satisfies(selected, within: $0)
                } adjust: {
                    self.adjust(toPickerWheelValue: value)
                }
                if met { return true }
                XCTFail(
                    "\(unmetMessage(name: name, condition: selected, timeout: timeout))\n\(debugDescription)",
                    file: file, line: line)
                return false
            }
        #endif
    }

    /// Whether a switch's value says it is on, or nil when it says neither, as for a mixed checkbox.
    func switchState(of value: Any?) -> Bool? {
        switch textValue(value) {
        case "1": true
        case "0": false
        default: nil
        }
    }
#endif
