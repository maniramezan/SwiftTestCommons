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
        let app = launchEditingSheet("sheet-list", orientation: .landscapeLeft)
        let list = app.collectionViews["items"]
        let bar = app.navigationBars["Items"]
        let barFrame = bar.frame
        XCTAssertTrue(
            list.scrollToHittable(app.staticTexts["item-20"], revealing: .below, maxAttempts: 30, in: app))
        XCTAssertEqual(bar.frame, barFrame, "Scrolling down moved the sheet.")
        // The first item now lies above the viewport, so these drags go down, toward the keyboard.
        XCTAssertTrue(
            list.scrollToHittable(app.staticTexts["item-0"], revealing: .above, maxAttempts: 30, in: app))
        XCTAssertEqual(bar.frame, barFrame, "Scrolling back up moved the sheet.")
    }

    @MainActor
    func testADragMovesTheContentByItsOwnLengthInPortrait() {
        let app = launchFixture("sheet-list")
        XCTAssertTrue(app.collectionViews["items"].waitToExist(timeout: .seconds(10)))
        assertDragsStopWhereTheyEnd(in: app, count: 3)
    }

    @MainActor
    func testADragMovesTheContentByItsOwnLengthAboveAKeyboard() {
        assertDragsStopWhereTheyEnd(in: launchEditingSheet("sheet-list", orientation: .landscapeLeft), count: 6)
    }

    @MainActor
    func testDragsPassNoTargetInTheMiddleOfAList() {
        let app = launchEditingSheet("sheet-list", orientation: .landscapeLeft)
        let list = app.collectionViews["items"]
        // Each target is about two short viewports below the one before, so a drag that coasts passes some.
        for index in [6, 12, 18, 24, 30] {
            let item = app.staticTexts["item-\(index)"]
            XCTAssertTrue(
                list.scrollToHittable(item, revealing: .below, maxAttempts: 7, in: app, named: "Item \(index)"))
        }
    }

    @MainActor
    func testDragsStayAboveAKeyboardAccessory() {
        let app = launchEditingSheet("sheet-list-accessory", orientation: .landscapeLeft)
        let list = app.collectionViews["items"]
        let done = app.buttons["accessory-done"]
        XCTAssertTrue(done.waitToExist(timeout: .seconds(5)))
        // Little more than one row stays visible when the keyboard also keeps room for suggestions.
        XCTAssertTrue(list.scrollToHittable(app.staticTexts["item-4"], revealing: .below, maxAttempts: 14, in: app))
        XCTAssertTrue(list.scrollToHittable(app.staticTexts["item-0"], revealing: .above, maxAttempts: 14, in: app))
        XCTAssertTrue(done.exists, "A drag pressed the toolbar's button.")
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

    /// Launches a sheet fixture and starts editing its amount, with the keyboard up.
    @MainActor
    private func launchEditingSheet(_ screen: String, orientation: UIDeviceOrientation) -> XCUIApplication {
        // Leaves the device upright for whatever runs next, also after a failure stops the test.
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
        let app = launchFixture(screen, orientation: orientation)
        XCTAssertTrue(app.textFields["amount"].waitToBeHittable(timeout: .seconds(10), named: "Amount"))
        app.textFields["amount"].tap()
        XCTAssertTrue(app.waitForKeyboard(timeout: .seconds(10)))
        return app
    }

    /// Makes `count` drags down the list of a sheet fixture and checks how far each moved the rows.
    @MainActor
    private func assertDragsStopWhereTheyEnd(in app: XCUIApplication, count: Int) {
        let list = app.collectionViews["items"]
        let top = max(list.frame.minY, app.navigationBars["Items"].frame.maxY)
        let bottom = app.isKeyboardShown ? keyboardTop(in: app) : min(list.frame.maxY, app.frame.maxY)
        // A drag spans 65% of the visible area. The scroll view follows after the first few points, and
        // typing suggestions can cover some of the area above the keys.
        let longest = (bottom - top) * 0.65
        var total: CGFloat = 0
        for drag in 1...count {
            let before = contentOffset(of: list)
            XCTAssertFalse(list.scroll(revealing: .below, until: app.staticTexts["missing"], maxAttempts: 1, in: app))
            let moved = contentOffset(of: list) - before
            XCTAssertLessThanOrEqual(moved, longest + 1, "Drag \(drag) coasted.")
            total += moved
        }
        // Judged together, because a busy simulator can drop a gesture, which the helper allows for.
        XCTAssertGreaterThanOrEqual(total, longest * CGFloat(count) / 2, "The drags fell short.")
    }

    /// Where the keyboard's keys begin. iOS 26 gives their frame in portrait screen coordinates, whose
    /// leading edge is the bottom in the orientation these tests use.
    @MainActor
    private func keyboardTop(in app: XCUIApplication) -> CGFloat {
        let keyboard = app.keyboards.firstMatch.frame
        return keyboard.height > app.frame.height ? app.frame.maxY - keyboard.maxX : keyboard.minY
    }

    /// How far the rows of a sheet fixture have scrolled, measured from two rows of its one row height.
    @MainActor
    private func contentOffset(of list: XCUIElement) -> CGFloat {
        let rows = list.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH 'item-'"))
            .allElementsBoundByIndex
            .compactMap { row -> (index: CGFloat, top: CGFloat)? in
                guard let snapshot = try? row.snapshot(), let index = Int(snapshot.identifier.dropFirst(5)) else {
                    return nil
                }
                return (CGFloat(index), snapshot.frame.minY)
            }
            .sorted { $0.index < $1.index }
        guard let first = rows.first, let last = rows.last, last.index > first.index else {
            XCTFail("Fewer than two rows are on screen.")
            return 0
        }
        let height = (last.top - first.top) / (last.index - first.index)
        return first.index * height - first.top
    }
}
