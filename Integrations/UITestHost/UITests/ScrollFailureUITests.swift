import SwiftTestCommonsXCUI
import XCTest

final class ScrollFailureUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testAnExhaustedRequiredScrollFailsOnce() {
        let app = launchFixture("split")
        let main = app.scrollViews["main"]
        XCTAssertTrue(main.waitToExist(timeout: .seconds(10)))
        XCTExpectFailure {
            XCTAssertFalse(
                main.scrollToHittable(
                    app.staticTexts["missing"], revealing: .below, maxAttempts: 1, in: app, named: "Missing"))
        } issueMatcher: { issue in
            issue.compactDescription.contains("Missing was not hittable after 1 of 1 allowed scroll gestures.")
        }
    }

    @MainActor
    func testAContainerTooShortToDragInIsNamedInTheFailure() {
        let app = launchFixture("split")
        XCTAssertTrue(app.staticTexts["Side 0"].waitToExist(timeout: .seconds(10)))
        XCTExpectFailure {
            XCTAssertFalse(
                app.staticTexts["Side 0"].scrollToHittable(
                    app.staticTexts["missing"], revealing: .below, maxAttempts: 30, in: app, named: "Missing"))
        } issueMatcher: { issue in
            issue.compactDescription.contains("Missing was not hittable after 0 of 30 allowed scroll gestures.")
                && issue.compactDescription.contains("no visible region")
        }
    }

    @MainActor
    func testAMissingContainerIsNamedInTheFailure() {
        let app = launchFixture("split")
        XCTAssertTrue(app.scrollViews["main"].waitToExist(timeout: .seconds(10)))
        XCTExpectFailure {
            XCTAssertFalse(
                app.scrollViews["missing"].scrollToHittable(
                    app.staticTexts["missing"], revealing: .below, maxAttempts: 1, in: app, named: "Missing"))
        } issueMatcher: { issue in
            issue.compactDescription.contains("The scroll container could not be read")
        }
    }
}
