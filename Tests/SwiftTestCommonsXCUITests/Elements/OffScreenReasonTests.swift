#if XCUI_AUTOMATION
    import CoreGraphics
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct OffScreenReasonTests {
        private static let frame = CGRect(x: 1, y: 2.5, width: 3, height: 4)
        private static let other = CGRect(x: 0, y: 0, width: 100, height: 200)

        @Test(arguments: [
            (
                OffScreenReason.unreadableElement(error: "No matches found."),
                "Its snapshot could not be read: No matches found."
            ),
            (
                .noArea(CGRect(x: 1, y: 2, width: 0, height: 4)),
                "Its frame (x: 1.0, y: 2.0, width: 0.0, height: 4.0) has no area."
            ),
            (.unreadableApp(error: "It is not running."), "The app's snapshot could not be read: It is not running."),
            (
                .outsideApp(frame: frame, app: other),
                "Its frame (x: 1.0, y: 2.5, width: 3.0, height: 4.0) lies outside the app's frame "
                    + "(x: 0.0, y: 0.0, width: 100.0, height: 200.0)."
            ),
            (
                .cutOff(frame: frame, container: other),
                "Its frame (x: 1.0, y: 2.5, width: 3.0, height: 4.0) is cut off by a container with frame "
                    + "(x: 0.0, y: 0.0, width: 100.0, height: 200.0)."
            ),
            (
                .frameMismatch(matches: 3, frame: frame),
                "No matching element in the app's snapshot has its frame "
                    + "(x: 1.0, y: 2.5, width: 3.0, height: 4.0); 3 matched."
            ),
            (.notHeld, "The app's snapshot does not hold it, and it is not hittable."),
        ])
        func `each reason is worded for a failure message`(reason: OffScreenReason, text: String) {
            #expect(reason.description == text)
        }
    }
#endif
