import XCTest

/// Launches the fixture app on one screen, after an optional configuration step.
@MainActor
func launchFixture(
    _ screen: String, orientation: UIDeviceOrientation = .portrait, configure: (XCUIApplication) -> Void = { _ in }
) -> XCUIApplication {
    let device = XCUIDevice.shared
    if device.orientation != orientation {
        device.orientation = orientation
    }
    let app = XCUIApplication()
    app.launchArguments = ["-FixtureScreen", screen]
    configure(app)
    app.launch()
    return app
}
