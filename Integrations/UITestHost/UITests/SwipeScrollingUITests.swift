import SwiftTestCommonsXCUI
import XCTest

final class SwipeScrollingUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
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
}
