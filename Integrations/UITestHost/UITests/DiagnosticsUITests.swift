import SwiftTestCommonsXCUI
import XCTest

final class DiagnosticsUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testDiagnosticsAreAttached() {
        let app = launchFixture("states")
        let status = app.staticTexts["status"]
        XCTAssertTrue(status.waitToExist(timeout: .seconds(10)))
        app.attachDiagnostics(named: "States", lifetime: .deleteOnSuccess)
        XCTAssertFalse(app.attachDiagnosticsIfFailed(self), "Nothing has failed.")
        XCTAssertTrue(status.attachScreenshot(named: "Status", lifetime: .deleteOnSuccess))
        XCTAssertFalse(app.staticTexts["missing"].attachScreenshot(named: "Missing"))
    }
}
