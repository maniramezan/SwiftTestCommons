import XCTest

/// Launches the fixture app on one screen, after an optional configuration step.
///
/// The orientation belongs to the device and outlives a test, and even a whole run that is stopped
/// before its teardown. Every launch therefore sets the one it needs instead of trusting the last test.
@MainActor
func launchFixture(
    _ screen: String, orientation: UIDeviceOrientation = .portrait, configure: (XCUIApplication) -> Void = { _ in }
) -> XCUIApplication {
    XCUIDevice.shared.orientation = orientation
    let app = XCUIApplication()
    app.launchArguments = ["-FixtureScreen", screen]
    configure(app)
    app.launch()
    return app
}
