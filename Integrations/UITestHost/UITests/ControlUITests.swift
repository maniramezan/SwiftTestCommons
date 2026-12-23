import SwiftTestCommonsXCUI
import XCTest

final class ControlUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testControlsReachTheirState() {
        let app = launchFixture("controls")
        let alerts = app.switches["alerts"]
        XCTAssertTrue(alerts.setSwitch(on: true, timeout: .seconds(10), named: "Alerts"))
        XCTAssertTrue(alerts.setSwitch(on: true, timeout: .seconds(5), named: "Alerts"))
        XCTAssertTrue(alerts.setSwitch(on: false, timeout: .seconds(5), named: "Alerts"))
        XCTAssertTrue(
            app.sliders["level"].adjustSlider(
                toNormalizedPosition: 0.7, tolerance: 0.1, timeout: .seconds(10), named: "Level"))
        XCTAssertTrue(
            app.pickerWheels.firstMatch.selectPickerWheelValue("Large", timeout: .seconds(10), named: "Size"))
        XCTAssertTrue(app.staticTexts["size"].waitForLabel("Size: Large", timeout: .seconds(5)))
    }
}
