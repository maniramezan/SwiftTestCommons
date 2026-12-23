#if XCUI_AUTOMATION
    import SwiftTestCommons
    import XCTest

    extension XCUIElement {
        /// Waits until this element stops moving, failing the test when it does not.
        ///
        /// Use it before reading frames or tapping something that slides into place. The element has
        /// settled once its frame, and with `includingContent` the frame of everything inside it, has
        /// stayed the same for `quietPeriod`. A missing element, or one without a usable frame, has
        /// not settled.
        ///
        /// - Parameters:
        ///   - quietPeriod: How long the frame must stay unchanged. It is part of the timeout, so keep
        ///     it shorter.
        ///   - includingContent: Whether descendants must be still too, as after a scroll.
        ///   - timeout: The nonnegative time to wait.
        ///   - prompts: System prompts to answer while the wait is unmet; see <doc:AnsweringSystemPrompts>.
        ///     Answering one restarts the timeout, once.
        ///   - lookFirst: Whether to answer a prompt already up before the first look.
        ///   - name: A name for the element, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the element settled in time. A false result has already failed the test.
        @discardableResult
        public func waitForStableFrame(
            quietPeriod: Duration = .milliseconds(300), includingContent: Bool = false, timeout: Duration,
            answering prompts: [SystemPrompt] = [], lookFirst: Bool = false,
            named name: String = "Element", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            let tracker = SettleTracker<[CGRect]>(quietPeriod: quietPeriod)
            let settled = waitAnswering(prompts, timeout: timeout, lookFirst: lookFirst, defaultApp: nil) { slice in
                poll(timeout: slice) {
                    tracker.isSettled(self.frameSignature(includingContent: includingContent), at: ContinuousClock.now)
                }
            }
            if settled { return true }
            XCTFail(
                "\(name) did not hold a usable frame still for \(quietPeriod) within \(timeout).\n\(debugDescription)",
                file: file, line: line)
            return false
        }

        /// The frames that tell whether this element moved, or nil without a usable frame.
        private func frameSignature(includingContent: Bool) -> [CGRect]? {
            guard let snapshot = try? snapshot(), FrameGeometry.isUsable(snapshot.frame) else { return nil }
            return includingContent ? ElementNode(snapshot).frameSignature : [snapshot.frame]
        }
    }
#endif
