import TestCommonsXCUI
import XCTest

final class KeyboardUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testReturnKeyDismissesTheSoftwareKeyboard() throws {
        let app = launchFixture("text")
        try showKeyboard(for: app.textFields["name"], in: app)
        XCTAssertTrue(app.keyboards.buttons["Return"].exists, "The return key is identified as Return.")
        XCTAssertTrue(dismissKeyboard(in: app, by: .returnKey(), timeout: 10))
        XCTAssertFalse(isKeyboardShown(in: app))
    }

    @MainActor
    func testSearchKeyDismissesTheSoftwareKeyboard() throws {
        let app = launchFixture("text")
        try showKeyboard(for: app.textFields["search"], in: app)
        XCTAssertTrue(app.keyboards.buttons["Search"].exists, "The return key is identified as Search.")
        XCTAssertTrue(KeyboardDismissal.returnKeyIdentifiers.contains("Search"))
        XCTAssertTrue(dismissKeyboard(in: app, by: .returnKey(), timeout: 10))
    }

    @MainActor
    func testTypingReturnDismissesWhenNoKeyMatches() throws {
        let app = launchFixture("text")
        try showKeyboard(for: app.textFields["name"], in: app)
        XCTAssertTrue(dismissKeyboard(in: app, by: .returnKey(identifiers: []), timeout: 10))
    }

    @MainActor
    func testTappingAnElementDismissesTheSoftwareKeyboard() throws {
        let app = launchFixture("text")
        try showKeyboard(for: app.textFields["name"], in: app)
        XCTAssertTrue(dismissKeyboard(in: app, by: .tapping(app.buttons["done"]), timeout: 10))
    }

    @MainActor
    func testHideKeyDismissesOnIPadAndFailsOnIPhone() throws {
        let app = launchFixture("text")
        try showKeyboard(for: app.textFields["name"], in: app)
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCTAssertTrue(dismissKeyboard(in: app, by: .hideKey(), timeout: 10))
            return
        }
        XCTExpectFailure {
            XCTAssertFalse(dismissKeyboard(in: app, by: .hideKey(), timeout: 10))
        } issueMatcher: { issue in
            issue.compactDescription.contains("Found no single on-screen keyboard key labeled")
        }
        XCTAssertTrue(isKeyboardShown(in: app))
    }

    @MainActor
    func testDismissingWithoutAKeyboardDoesNothing() {
        let app = launchFixture("text")
        XCTAssertFalse(isKeyboardShown(in: app))
        XCTAssertTrue(dismissKeyboard(in: app, by: .returnKey(), timeout: 1))
    }

    /// Focuses `field` and waits for the software keyboard, skipping when the simulator keeps it
    /// minimized, as one that has seen a hardware keyboard does. CI fails on any skipped test.
    @MainActor
    private func showKeyboard(for field: XCUIElement, in app: XCUIApplication) throws {
        XCTAssertTrue(waitForHittability(field, timeout: 10, named: "Field"))
        field.tap()
        let deadline = Date().addingTimeInterval(5)
        while !isKeyboardShown(in: app), Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        try XCTSkipUnless(isKeyboardShown(in: app), "The simulator keeps the software keyboard minimized.")
    }
}
