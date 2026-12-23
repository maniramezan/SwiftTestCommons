import SwiftTestCommonsXCUI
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
        XCTAssertTrue(name.waitToBeHittable(timeout: .seconds(10), named: "Name"))
        XCTAssertFalse(app.isKeyboardShown)
        XCTAssertTrue(app.dismissKeyboard(by: .returnKey(), timeout: .seconds(1)), "No keyboard is nothing to do.")

        name.tap()
        XCTAssertTrue(app.waitForKeyboard(timeout: .seconds(10)))
        XCTAssertEqual(returnKeys(identified: "Return", in: app).count, 1)
        XCTAssertTrue(app.dismissKeyboard(by: .returnKey(), timeout: .seconds(10)))
        XCTAssertFalse(app.isKeyboardShown)

        search.tap()
        XCTAssertTrue(app.waitForKeyboard(timeout: .seconds(10)))
        XCTAssertEqual(returnKeys(identified: "Search", in: app).count, 1)
        XCTAssertTrue(app.dismissKeyboard(by: .returnKey(), timeout: .seconds(10)))

        name.tap()
        XCTAssertTrue(app.waitForKeyboard(timeout: .seconds(10)))
        XCTAssertTrue(
            app.dismissKeyboard(by: .returnKey(identifiers: []), timeout: .seconds(10)),
            "With no key to tap, a typed return dismisses.")
    }

    @MainActor
    func testTheReturnKeyDismissesTheKeyboardInLandscape() {
        // Leaves the device upright for whatever runs next, also after a failure stops the test.
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
        let app = launchFixture("text", orientation: .landscapeLeft)
        let name = app.textFields["name"]
        XCTAssertTrue(name.waitToBeHittable(timeout: .seconds(10), named: "Name"))
        name.tap()
        XCTAssertTrue(app.waitForKeyboard(timeout: .seconds(10)))
        XCTAssertTrue(app.dismissKeyboard(by: .returnKey(), timeout: .seconds(10)))
        XCTAssertFalse(app.isKeyboardShown)
    }

    @MainActor
    func testOtherDismissals() {
        let app = launchFixture("text")
        let name = app.textFields["name"]
        let done = app.buttons["done"]
        XCTAssertTrue(name.waitToBeHittable(timeout: .seconds(10), named: "Name"))

        name.tap()
        XCTAssertTrue(app.waitForKeyboard(timeout: .seconds(10)))
        XCTAssertTrue(app.dismissKeyboard(by: .tapping(done), timeout: .seconds(10)))

        name.tap()
        XCTAssertTrue(app.waitForKeyboard(timeout: .seconds(10)))
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCTAssertTrue(app.dismissKeyboard(by: .hideKey(), timeout: .seconds(10)))
            name.tap()
            XCTAssertTrue(app.waitForKeyboard(timeout: .seconds(10)))
        } else {
            XCTExpectFailure {
                XCTAssertFalse(app.dismissKeyboard(by: .hideKey(), timeout: .seconds(10)))
            } issueMatcher: { issue in
                issue.compactDescription.contains("Found no single on-screen keyboard key labeled")
            }
            XCTAssertTrue(app.isKeyboardShown, "An iPhone keyboard has no hide key.")
            XCTExpectFailure {
                XCTAssertFalse(app.waitForKeyboardHidden(timeout: .milliseconds(300)))
            } issueMatcher: { issue in
                issue.compactDescription.contains("The keyboard was still on screen")
            }
        }

        XCTExpectFailure {
            XCTAssertFalse(app.dismissKeyboard(by: KeyboardDismissal { _ in false }, timeout: .seconds(10)))
        } issueMatcher: { issue in
            issue.compactDescription.contains("The keyboard dismissal found nothing to press")
        }
        let custom = KeyboardDismissal { app in
            app.buttons["done"].tap()
            return true
        }
        XCTAssertTrue(app.dismissKeyboard(by: custom, timeout: .seconds(10)))
        XCTAssertTrue(app.waitForKeyboardHidden(timeout: .seconds(1)))
    }

    /// iOS 26 reports a landscape keyboard and its keys in portrait coordinates.
    @MainActor
    func testALandscapeKeyboardIsSeenAndDismissed() {
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
        let app = launchFixture("text", orientation: .landscapeLeft)
        XCTAssertTrue(app.textFields["name"].tapWhenHittable(timeout: .seconds(10), named: "Name"))
        XCTAssertTrue(app.waitForKeyboard(timeout: .seconds(10)))
        XCTAssertTrue(app.dismissKeyboard(by: .returnKey(), timeout: .seconds(10)))
        XCTAssertFalse(app.isKeyboardShown)
    }

    /// The keyboard's keys with `identifier`, matched the way the return key dismissal finds them.
    @MainActor
    private func returnKeys(identified identifier: String, in app: XCUIApplication) -> XCUIElementQuery {
        app.keyboards.buttons.matching(NSPredicate(format: "identifier == %@", identifier))
    }
}
