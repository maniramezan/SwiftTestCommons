import TestCommonsXCUI
import XCTest

final class ScrollingUITests: XCTestCase {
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

    @MainActor
    func testSwipesStopOnceTheTargetIsHittable() {
        let app = launchFixture("split")
        let main = app.scrollViews["main"]
        XCTAssertTrue(main.waitToExist(timeout: .seconds(10)))
        XCTAssertTrue(
            main.scroll(revealing: .below, until: app.staticTexts["row-30"], maxAttempts: 20, by: .swipe(.slow)))
        XCTAssertTrue(
            main.scroll(revealing: .above, until: app.staticTexts["row-0"], maxAttempts: 20, by: .swipe(.default)))
        XCTAssertFalse(
            main.scroll(revealing: .below, until: app.staticTexts["missing"], maxAttempts: 0, by: .swipe(.default)))
    }

    @MainActor
    func testHorizontalScrollsRevealCardsInBothDirections() {
        let app = launchFixture("carousel")
        let carousel = app.scrollViews["carousel"]
        let first = app.staticTexts["card-0"]
        XCTAssertTrue(carousel.waitToExist(timeout: .seconds(10)))
        XCTAssertTrue(
            carousel.scroll(
                revealing: .after(.leftToRight), until: app.staticTexts["card-20"], maxAttempts: 30, in: app))
        XCTAssertTrue(carousel.scroll(revealing: .before(.leftToRight), until: first, maxAttempts: 30, in: app))
        XCTAssertTrue(
            carousel.scroll(
                revealing: .after(.leftToRight), until: app.staticTexts["card-12"], maxAttempts: 20, by: .swipe(.slow)))
        XCTAssertTrue(
            carousel.scroll(revealing: .before(.leftToRight), until: first, maxAttempts: 20, by: .swipe(.default)))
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
    func testDragsInASheetStartBelowItsNavigationBar() {
        // A teardown block also runs after a failure stops the test, so no later test starts in landscape.
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = launchFixture("sheet-list")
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
    func testPullingRefreshesTheList() {
        let app = launchFixture("refresh")
        let list = app.collectionViews["entries"]
        let refreshes = app.staticTexts["refreshes"]
        XCTAssertTrue(refreshes.waitForLabel("Refreshes: 0", timeout: .seconds(10)))
        XCTAssertTrue(list.pullToRefresh(in: app))
        XCTAssertTrue(refreshes.waitForLabel(.differs(from: "Refreshes: 0"), timeout: .seconds(5)))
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
            issue.compactDescription.contains("Missing was not hittable after 1 scroll gestures")
        }
    }
}
