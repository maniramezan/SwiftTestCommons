import SwiftTestCommonsXCUI
import XCTest

final class LaunchConfigurationUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func rowItems(in app: XCUIApplication) -> [XCUIElement] {
        let items = (1...4).map { app.staticTexts["item-\($0)"] }
        XCTAssertTrue(items[3].waitToExist(timeout: .seconds(10), named: "Last item"))
        return items
    }

    @MainActor
    func testForcedRightToLeftLayoutMirrorsTheRow() {
        let app = launchFixture("row") { $0.configureLayoutDirection(.rightToLeft) }
        let items = rowItems(in: app)
        XCTAssertReadingOrder(items, direction: .rightToLeft, named: "Forced right to left")
        XCTAssertReadingOrder(items.map(\.frame), direction: .rightToLeft, named: "Forced right to left")
    }

    @MainActor
    func testLayoutAssertionsReadElements() {
        let app = launchFixture("row") { $0.configureLayoutDirection(.leftToRight) }
        let items = rowItems(in: app)
        XCTAssertReadingOrder(items, direction: .leftToRight, named: "Items")
        XCTAssertNoOverlap(items, named: "Items")
        XCTAssertAligned(items, along: .row, named: "Items")
        XCTAssertContained(items[0], in: app, named: "First item")
        XCTExpectFailure {
            XCTAssertNoOverlap([items[0], app.staticTexts["missing"]], named: "Items")
        } issueMatcher: { issue in
            issue.compactDescription.contains("could not read the frame of item 1")
        }
    }

    @MainActor
    func testTheAppSeesItsLaunchConfiguration() {
        let app = launchFixture("environment") { app in
            app.configureLocale(language: "en", locale: "en_GB")
            app.configureContentSizeCategory(.accessibilityExtraLarge)
            app.configureTimeZone(TimeZone(identifier: "Asia/Tokyo") ?? .gmt)
            app.configureEnvironment(["FIXTURE_FLAG": "set"])
        }
        XCTAssertTrue(app.staticTexts["time-zone"].waitForLabel("Asia/Tokyo", timeout: .seconds(10)))
        XCTAssertTrue(app.staticTexts["locale"].waitForLabel(.hasPrefix("en_GB"), timeout: .seconds(1)))
        XCTAssertTrue(app.staticTexts["flag"].waitForLabel("set", timeout: .seconds(1)))
        XCTAssertTrue(app.staticTexts["text-size"].waitForLabel("accessibility", timeout: .seconds(1)))
    }
}
