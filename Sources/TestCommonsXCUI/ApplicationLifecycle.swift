#if XCUI_AUTOMATION
    import XCTest

    extension XCUIApplication {
        /// Waits until this app is in `state`, failing the test when it is not.
        /// - Parameters:
        ///   - state: The state to wait for, such as `.runningForeground`.
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the app, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the app reached the state in time. A false result has already failed the
        ///   test.
        @discardableResult
        public func waitForState(
            _ state: XCUIApplication.State, timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "App", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            waitForState(
                in: [state], timeout: timeout, answering: prompts, lookFirst: lookFirst, name: name, file: file,
                line: line)
        }

        /// Terminates this app, launches it again, and waits until it is in the foreground, failing
        /// the test when it does not get there.
        ///
        /// Use it to check what the app restores. It launches with the current launch arguments and
        /// environment, so change them before the call when the second launch should differ.
        /// - Parameters:
        ///   - timeout: The nonnegative time to wait for the app to stop and then to be in the
        ///     foreground. XCTest's own launch has its own limit, which does not count toward it.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the app, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the app stopped and came to the foreground in time. A false result has
        ///   already failed the test.
        @discardableResult
        public func relaunch(
            timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "App", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            let start = WaitBudget(timeout)
            terminate()
            guard
                waitForState(
                    in: [.notRunning], timeout: timeout, answering: [], lookFirst: false, name: name, file: file,
                    line: line)
            else { return false }
            let remaining = start.remaining
            launch()
            return waitForState(
                .runningForeground, timeout: remaining, answering: prompts, lookFirst: lookFirst, named: name,
                file: file, line: line)
        }

        #if !os(macOS) && !targetEnvironment(macCatalyst)
            /// Sends this app to the background with the Home button, and optionally brings it back,
            /// failing the test when it does not get there.
            ///
            /// Available on iOS, iPadOS, tvOS, visionOS, and watchOS.
            /// - Parameters:
            ///   - reactivating: Whether to activate the app again once it is in the background.
            ///   - timeout: The nonnegative time for the whole call.
            ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
            ///     Answering one restarts the timeout, once.
            ///   - lookFirst: Whether to answer a prompt already up before the first look.
            ///   - name: A name for the app, used in the failure message.
            ///   - file: The file to report a failure in. Defaults to the caller's.
            ///   - line: The line to report a failure at. Defaults to the caller's.
            /// - Returns: Whether the app reached the background, and the foreground again when asked, in
            ///   time. A false result has already failed the test.
            @discardableResult
            public func sendToBackground(
                thenReactivate reactivating: Bool = false, timeout: Duration,
                answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
                named name: String = "App", file: StaticString = #filePath, line: UInt = #line
            ) -> Bool {
                let budget = WaitBudget(timeout)
                #if os(tvOS)
                    XCUIRemote.shared.press(.home)
                #else
                    XCUIDevice.shared.press(.home)
                #endif
                guard
                    waitForState(
                        in: [.runningBackground, .runningBackgroundSuspended], timeout: timeout, answering: prompts,
                        lookFirst: lookFirst, name: name, file: file, line: line)
                else { return false }
                guard reactivating else { return true }
                activate()
                return waitForState(
                    .runningForeground, timeout: budget.remaining, answering: prompts, lookFirst: lookFirst,
                    named: name, file: file, line: line)
            }
        #endif

        private func waitForState(
            in states: [XCUIApplication.State], timeout: Duration, answering prompts: [SystemPrompt], lookFirst: Bool,
            name: String, file: StaticString, line: UInt
        ) -> Bool {
            var last = XCUIApplication.State.unknown
            let reached = waitAnswering(prompts, timeout: timeout, lookFirst: lookFirst, defaultApp: self) { slice in
                poll(timeout: slice) {
                    last = self.state
                    return states.contains(last)
                }
            }
            if reached { return true }
            let expected = states.map(stateName).joined(separator: " or ")
            XCTFail(
                "\(name): expected it to be \(expected) within \(timeout), but it was \(stateName(last)).",
                file: file, line: line)
            return false
        }
    }

    /// A readable name for an application state.
    func stateName(_ state: XCUIApplication.State) -> String {
        #if !os(macOS)
            if state == .runningBackgroundSuspended { return "suspended in the background" }
        #endif
        switch state {
        case .unknown: return "in an unknown state"
        case .notRunning: return "not running"
        case .runningBackground: return "running in the background"
        case .runningForeground: return "running in the foreground"
        default: return "in state \(state.rawValue)"
        }
    }
#endif
