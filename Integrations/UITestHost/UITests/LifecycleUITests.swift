import SwiftTestCommonsXCUI
import XCTest

final class LifecycleUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testTheAppGoesToTheBackgroundAndReturns() {
        let app = launchFixture("environment")
        XCTAssertTrue(app.waitForState(.runningForeground, timeout: .seconds(10)))
        XCTAssertTrue(app.sendToBackground(timeout: .seconds(10)))
        app.activate()
        XCTAssertTrue(app.waitForState(.runningForeground, timeout: .seconds(10)))
        XCTAssertTrue(app.sendToBackground(thenReactivate: true, timeout: .seconds(20)))
        XCTExpectFailure {
            XCTAssertFalse(app.waitForState(.notRunning, timeout: .milliseconds(300), named: "Fixture"))
        } issueMatcher: { issue in
            issue.compactDescription.contains("Fixture: expected it to be not running")
        }
    }

    @MainActor
    func testRelaunchingStartsTheAppAgain() {
        let app = launchFixture("environment")
        let launches = app.staticTexts["launches"]
        XCTAssertTrue(launches.waitToExist(timeout: .seconds(10)))
        let before = launches.label
        XCTAssertTrue(app.relaunch(timeout: .seconds(20)))
        XCTAssertTrue(launches.waitForLabel(.differs(from: before), timeout: .seconds(10)))
    }
}
