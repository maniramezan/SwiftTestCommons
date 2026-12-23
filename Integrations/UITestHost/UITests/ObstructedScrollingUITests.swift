import SwiftTestCommonsXCUI
import XCTest

final class ObstructedScrollingUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testDragsInASheetStartBelowItsNavigationBar() {
        // A teardown block also runs after a failure stops the test, so no later test starts in landscape.
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
        let app = launchFixture("sheet-list", orientation: .landscapeLeft)
        let list = app.collectionViews["items"]
        let bar = app.navigationBars["Items"]
        let amount = app.textFields["amount"]
        XCTAssertTrue(amount.waitToExist(timeout: .seconds(10)))
        amount.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitToExist(timeout: .seconds(10)))
        let barFrame = bar.frame
        XCTAssertTrue(
            list.scrollToHittable(app.staticTexts["item-39"], revealing: .below, maxAttempts: 30, in: app))
        XCTAssertEqual(bar.frame, barFrame, "Scrolling down moved the sheet.")
        // The first item now lies above the viewport, so these drags go down, toward the keyboard.
        XCTAssertTrue(
            list.scrollToHittable(app.staticTexts["item-0"], revealing: .above, maxAttempts: 30, in: app))
        XCTAssertEqual(bar.frame, barFrame, "Scrolling back up moved the sheet.")
    }

    @MainActor
    func testDragsStartAboveAToolbarAndATabBar() {
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
        let app = launchFixture("bottom-bars", orientation: .landscapeLeft)
        let list = app.collectionViews["entries"]
        XCTAssertTrue(app.buttons["Archive"].waitToExist(timeout: .seconds(10)))
        XCTAssertTrue(
            list.scrollToHittable(app.staticTexts["entry-39"], revealing: .below, maxAttempts: 30, in: app))
        XCTAssertTrue(
            list.scrollToHittable(app.staticTexts["entry-0"], revealing: .above, maxAttempts: 30, in: app))
    }
}
