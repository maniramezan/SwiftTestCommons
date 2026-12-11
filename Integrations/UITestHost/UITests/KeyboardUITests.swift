import TestCommonsXCUI
import XCTest

final class KeyboardUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testReturnKeysDismissTheSoftwareKeyboard() {
        let app = launchFixture("text")
        let name = app.textFields["name"]
        let search = app.textFields["search"]
        XCTAssertTrue(waitForHittability(name, timeout: 10, named: "Name"))
        XCTAssertFalse(isKeyboardShown(in: app))
        XCTAssertTrue(dismissKeyboard(in: app, by: .returnKey(), timeout: 1), "No keyboard is nothing to do.")

        name.tap()
        XCTAssertTrue(waitForKeyboard(in: app, timeout: 10))
        XCTAssertEqual(returnKeys(identified: "Return", in: app).count, 1)
        XCTAssertTrue(dismissKeyboard(in: app, by: .returnKey(), timeout: 10))
        XCTAssertFalse(isKeyboardShown(in: app))

        search.tap()
        XCTAssertTrue(waitForKeyboard(in: app, timeout: 10))
        XCTAssertEqual(returnKeys(identified: "Search", in: app).count, 1)
        XCTAssertTrue(dismissKeyboard(in: app, by: .returnKey(), timeout: 10))

        name.tap()
        XCTAssertTrue(waitForKeyboard(in: app, timeout: 10))
        XCTAssertTrue(
            dismissKeyboard(in: app, by: .returnKey(identifiers: []), timeout: 10),
            "With no key to tap, a typed return dismisses.")
    }

    @MainActor
    func testOtherDismissals() {
        let app = launchFixture("text")
        let name = app.textFields["name"]
        let done = app.buttons["done"]
        XCTAssertTrue(waitForHittability(name, timeout: 10, named: "Name"))

        name.tap()
        XCTAssertTrue(waitForKeyboard(in: app, timeout: 10))
        XCTAssertTrue(dismissKeyboard(in: app, by: .tapping(done), timeout: 10))

        name.tap()
        XCTAssertTrue(waitForKeyboard(in: app, timeout: 10))
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCTAssertTrue(dismissKeyboard(in: app, by: .hideKey(), timeout: 10))
            name.tap()
            XCTAssertTrue(waitForKeyboard(in: app, timeout: 10))
        } else {
            XCTExpectFailure {
                XCTAssertFalse(dismissKeyboard(in: app, by: .hideKey(), timeout: 10))
            } issueMatcher: { issue in
                issue.compactDescription.contains("Found no single on-screen keyboard key labeled")
            }
            XCTAssertTrue(isKeyboardShown(in: app), "An iPhone keyboard has no hide key.")
        }

        XCTExpectFailure {
            XCTAssertFalse(dismissKeyboard(in: app, by: KeyboardDismissal { _ in false }, timeout: 10))
        } issueMatcher: { issue in
            issue.compactDescription.contains("The keyboard dismissal found nothing to press")
        }
        let custom = KeyboardDismissal { app in
            app.buttons["done"].tap()
            return true
        }
        XCTAssertTrue(dismissKeyboard(in: app, by: custom, timeout: 10))
    }

    /// The keyboard's keys with `identifier`, matched the way the return key dismissal finds them.
    @MainActor
    private func returnKeys(identified identifier: String, in app: XCUIApplication) -> XCUIElementQuery {
        app.keyboards.buttons.matching(NSPredicate(format: "identifier == %@", identifier))
    }
}
