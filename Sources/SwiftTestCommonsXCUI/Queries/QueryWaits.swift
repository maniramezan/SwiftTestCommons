#if XCUI_AUTOMATION
    import XCTest

    extension XCUIElementQuery {
        /// Waits until this query matches exactly `count` elements, failing the test when it does not.
        ///
        /// - Parameters:
        ///   - count: The nonnegative number of matches expected.
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the query, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the count matched in time. A false result has already failed the test.
        /// - Precondition: `count` is not negative.
        @discardableResult
        public func waitForCount(
            _ count: Int, timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Query", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            precondition(count >= 0, "The expected count must not be negative.")
            return waitForCount(
                in: count...count, expected: "\(count)", timeout: timeout, answering: prompts, lookFirst: lookFirst,
                name: name, file: file, line: line)
        }

        /// Waits until the number of matches lies in `range`, failing the test when it does not.
        ///
        /// Pass `1...` for at least one match, `...3` for at most three, or `2...4` for a span.
        ///
        /// - Parameters:
        ///   - range: The numbers of matches to accept.
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the query, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the count matched in time. A false result has already failed the test.
        @discardableResult
        public func waitForCount(
            in range: some RangeExpression<Int>, timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Query", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            waitForCount(
                in: range, expected: "a count in \(range)", timeout: timeout, answering: prompts, lookFirst: lookFirst,
                name: name, file: file, line: line)
        }

        /// Waits until exactly `count` of this query's elements are selected, failing the test when
        /// they are not.
        ///
        /// The query must match at least one element, so expecting zero selected cannot pass on a
        /// screen that has not loaded. Elements are counted as reported, never merged, so use a
        /// query that names only the selectable items.
        ///
        /// - Parameters:
        ///   - count: The nonnegative number of elements that should be selected.
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the query, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the count matched in time. A false result has already failed the test.
        /// - Precondition: `count` is not negative.
        @discardableResult
        public func waitForSelectedCount(
            _ count: Int, timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Query", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            precondition(count >= 0, "The expected count must not be negative.")
            let selected = matching(ElementCondition.selectedPredicate)
            var outcome = SelectedCountOutcome.noCandidates
            _ = waitAnswering(prompts, timeout: timeout, lookFirst: lookFirst, defaultApp: nil) { slice in
                poll(timeout: slice) {
                    outcome = .evaluate(
                        candidates: self.count, selected: { selected.count }, expected: count)
                    return outcome == .matched
                }
            }
            guard let message = outcome.failureMessage(named: name, timeout: timeout) else { return true }
            XCTFail("\(message)\n\(debugDescription)", file: file, line: line)
            return false
        }

        private func waitForCount(
            in range: some RangeExpression<Int>, expected: String, timeout: Duration,
            answering prompts: [SystemPrompt], lookFirst: Bool, name: String, file: StaticString, line: UInt
        ) -> Bool {
            var found = 0
            let matched = waitAnswering(prompts, timeout: timeout, lookFirst: lookFirst, defaultApp: nil) { slice in
                poll(timeout: slice) {
                    found = self.count
                    return range.contains(found)
                }
            }
            if matched { return true }
            XCTFail(
                "\(name) did not match \(expected) elements within \(timeout); found \(found).\n\(debugDescription)",
                file: file, line: line)
            return false
        }
    }
#endif
