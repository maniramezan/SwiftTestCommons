import SwiftTestCommonsXCUI
import XCTest

final class DeviceUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testTheAppearanceIsSetAndRestored() {
        let app = launchFixture("environment")
        let appearance = app.staticTexts["appearance"]
        XCTAssertTrue(appearance.waitToExist(timeout: .seconds(10)))
        let before = appearance.label
        let changed = XCUIDevice.shared.withAppearance(before == "dark" ? .light : .dark) {
            appearance.satisfies(.label(.differs(from: before)), within: .seconds(5))
        }
        XCTAssertTrue(changed, "The app did not follow the device's appearance.")
        XCTAssertTrue(appearance.waitForLabel(.equals(before), timeout: .seconds(5)))
    }

    @MainActor
    func testTheAppearanceIsRestoredAfterAsynchronousWork() async {
        let app = launchFixture("environment")
        let appearance = app.staticTexts["appearance"]
        XCTAssertTrue(appearance.waitToExist(timeout: .seconds(10)))
        let before = appearance.label
        let changed = await XCUIDevice.shared.withAppearance(before == "dark" ? .light : .dark) {
            await Task.yield()
            return appearance.satisfies(.label(.differs(from: before)), within: .seconds(5))
        }
        XCTAssertTrue(changed, "The app did not follow the device's appearance.")
        XCTAssertTrue(appearance.waitForLabel(.equals(before), timeout: .seconds(5)))
    }

    @MainActor
    func testTheOrientationIsRestored() async {
        // Starting from landscape would hide a turn that is never undone.
        XCUIDevice.shared.orientation = .portrait
        let during = XCUIDevice.shared.withOrientation(.landscapeLeft) { XCUIDevice.shared.orientation }
        XCTAssertEqual(during, .landscapeLeft)
        XCTAssertEqual(XCUIDevice.shared.orientation, .portrait)
        let duringAsync = await XCUIDevice.shared.withOrientation(.landscapeRight) {
            await Task.yield()
            return XCUIDevice.shared.orientation
        }
        XCTAssertEqual(duringAsync, .landscapeRight)
        XCTAssertEqual(XCUIDevice.shared.orientation, .portrait)
    }
}
