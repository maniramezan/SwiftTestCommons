#if XCUI_AUTOMATION
    import SwiftTestCommons
    import XCTest

    extension XCUIApplication {
        /// Attaches this app's screenshot and accessibility hierarchy to the running test.
        ///
        /// They show in the test's results under an activity named after `name`.
        /// - Parameters:
        ///   - name: The beginning of the attachments' names.
        ///   - lifetime: Whether the attachments stay after a test that passes.
        public func attachDiagnostics(
            named name: String = "Diagnostics", lifetime: XCTAttachment.Lifetime = .keepAlways
        ) {
            XCTContext.runActivity(named: "\(name) diagnostics") { activity in
                let screenshot = XCTAttachment(screenshot: screenshot())
                screenshot.name = "\(name) screenshot"
                screenshot.lifetime = lifetime
                activity.add(screenshot)
                let hierarchy = XCTAttachment(string: debugDescription)
                hierarchy.name = "\(name) UI hierarchy"
                hierarchy.lifetime = lifetime
                activity.add(hierarchy)
            }
        }

        /// Attaches this app's screenshot and accessibility hierarchy when `testCase` has failed.
        ///
        /// Call it from `tearDown`, while the app is still running. A test that passes costs nothing.
        /// An app that is not running has nothing to capture and is skipped.
        /// - Parameters:
        ///   - testCase: The test that may have failed.
        ///   - name: The beginning of the attachments' names.
        /// - Returns: Whether the test had failed and diagnostics were attached.
        @discardableResult
        public func attachDiagnosticsIfFailed(_ testCase: XCTestCase, named name: String = "Failure") -> Bool {
            guard let run = testCase.testRun, run.totalFailureCount > 0, isRunning(state) else { return false }
            attachDiagnostics(named: name)
            return true
        }
    }

    extension XCUIElement {
        /// Attaches a screenshot of just this element to the running test.
        ///
        /// A missing element, or one without a usable frame, is skipped instead of failing the test.
        /// - Parameters:
        ///   - name: The attachment's name.
        ///   - lifetime: Whether the attachment stays after a test that passes.
        /// - Returns: Whether a screenshot was attached.
        @discardableResult
        public func attachScreenshot(
            named name: String = "Element", lifetime: XCTAttachment.Lifetime = .keepAlways
        ) -> Bool {
            guard let frame = try? snapshot().frame, FrameGeometry.isUsable(frame) else { return false }
            XCTContext.runActivity(named: "\(name) screenshot") { activity in
                let attachment = XCTAttachment(screenshot: screenshot())
                attachment.name = name
                attachment.lifetime = lifetime
                activity.add(attachment)
            }
            return true
        }
    }
#endif
