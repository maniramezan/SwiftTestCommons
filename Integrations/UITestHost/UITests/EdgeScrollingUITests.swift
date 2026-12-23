import SwiftTestCommonsXCUI
import XCTest

final class EdgeScrollingUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testScrollingToEachEdge() {
        let app = launchFixture("split")
        let main = app.scrollViews["main"]
        XCTAssertTrue(main.waitToExist(timeout: .seconds(10)))
        XCTAssertTrue(main.scrollToEdge(.below, maxAttempts: 40, in: app))
        XCTAssertTrue(app.staticTexts["row-79"].isSafelyHittable(within: app.frame))
        XCTAssertTrue(main.scrollToEdge(.above, maxAttempts: 40, in: app))
        XCTAssertTrue(app.staticTexts["row-0"].isSafelyHittable(within: app.frame))
        XCTAssertFalse(main.scrollToEdge(.below, maxAttempts: 1, in: app))
    }

    @MainActor
    func testPullingRefreshesTheList() {
        let app = launchFixture("refresh")
        let list = app.collectionViews["entries"]
        let refreshes = app.staticTexts["refreshes"]
        XCTAssertTrue(refreshes.waitForLabel("Refreshes: 0", timeout: .seconds(10)))
        XCTAssertTrue(list.pullToRefresh(in: app))
        XCTAssertTrue(refreshes.waitForLabel(.differs(from: "Refreshes: 0"), timeout: .seconds(5)))
    }
}
