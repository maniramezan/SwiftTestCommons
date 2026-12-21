#if XCUI_AUTOMATION
    import XCTest

    extension XCUIElementQuery {
        /// Looks once for the elements of this query that are hittable, without failing the test.
        ///
        /// Elements are read in order and the look stops at the second hittable one. Hittability is
        /// read as ``ElementCondition/hittable`` reads it.
        /// - Returns: Whether none, one, or several elements are hittable, with the element when
        ///   there is exactly one.
        public func hittableMatch() -> HittableMatch {
            switch SoleMatch(in: allElementsBoundByIndex, where: { ElementCondition.hittable.holds(ElementLook($0)) }) {
            case .none: .none
            case .one(let element): .unique(element)
            case .several: .ambiguous
            }
        }

        /// Waits until exactly one of this query's elements is hittable, failing the test when it is
        /// not.
        ///
        /// The failure message says whether none or several were hittable at the last look, which
        /// tells a screen that has not loaded from an identifier used twice.
        ///
        /// - Parameters:
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the query, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: The one hittable element, or `nil` when there was not exactly one in time, which
        ///   has already failed the test.
        @discardableResult
        public func waitForUniqueHittable(
            timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Query", file: StaticString = #filePath, line: UInt = #line
        ) -> XCUIElement? {
            var match = HittableMatch.none
            _ = waitAnswering(prompts, timeout: timeout, lookFirst: lookFirst, defaultApp: nil) { slice in
                poll(timeout: slice) {
                    match = self.hittableMatch()
                    if case .unique = match { return true }
                    return false
                }
            }
            let found: String
            switch match {
            case .unique(let element): return element
            case .none: found = "none"
            case .ambiguous: found = "more than one"
            }
            XCTFail(
                "\(name): expected exactly one hittable element within \(timeout), found \(found).\n\(debugDescription)",
                file: file, line: line)
            return nil
        }
    }
#endif
