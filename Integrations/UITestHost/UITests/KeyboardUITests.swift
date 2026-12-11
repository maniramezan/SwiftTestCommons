import TestCommonsXCUI
import XCTest

final class KeyboardUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testReturnKeyDismissesTheSoftwareKeyboard() throws {
        let app = launchFixture("text")
        XCTAssertTrue(waitForHittability(app.textFields["search"], timeout: 10, named: "Search"))
        app.textFields["search"].tap()
        let deadline = Date().addingTimeInterval(5)
        while !isKeyboardShown(in: app), Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        // A simulator that has seen a hardware keyboard keeps the software keyboard minimized.
        try XCTSkipUnless(isKeyboardShown(in: app), "The simulator keeps the software keyboard minimized.")
        XCTAssertTrue(dismissKeyboard(in: app, usingReturnKey: true, timeout: 10))
        XCTAssertFalse(isKeyboardShown(in: app))
    }

    @MainActor
    func testDismissingWithoutAKeyboardDoesNothing() {
        let app = launchFixture("text")
        XCTAssertFalse(isKeyboardShown(in: app))
        XCTAssertTrue(dismissKeyboard(in: app, timeout: 1))
    }
}
