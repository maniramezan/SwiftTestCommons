import SwiftTestCommonsXCUI
import XCTest

final class DragScrollingUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testDragsRevealRowsInTheOwningContainerAndReturn() {
        let app = launchFixture("split")
        let main = app.scrollViews["main"]
        XCTAssertTrue(main.waitToExist(timeout: .seconds(10)))
        XCTAssertTrue(main.scrollToHittable(app.staticTexts["row-60"], revealing: .below, maxAttempts: 30, in: app))
        // The first row now lies above the viewport, so the drags must turn back at the end.
        XCTAssertTrue(app.scroll(revealing: .below, until: app.staticTexts["row-0"], maxAttempts: 40, in: app))
    }

    @MainActor
    func testARevealAboveLooksAboveTheViewportFirst() {
        let app = launchFixture("split")
        let main = app.scrollViews["main"]
        XCTAssertTrue(main.waitToExist(timeout: .seconds(10)))
        XCTAssertTrue(main.scroll(revealing: .below, until: app.staticTexts["row-60"], maxAttempts: 30, in: app))
        // The lazy list has released row 0, so only the right first direction finds it in budget.
        let firstRow = app.staticTexts["row-0"]
        XCTAssertFalse(firstRow.exists, "Row 0 left the hierarchy.")
        XCTAssertTrue(main.scroll(revealing: .above, until: firstRow, maxAttempts: 14, in: app))
    }
}
