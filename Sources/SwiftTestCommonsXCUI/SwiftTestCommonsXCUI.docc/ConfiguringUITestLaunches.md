# Configuring UI test launches

Launch the app in a known locale, layout direction, text size, time zone, and environment.

## Overview

Configure an application before launching it. Each call replaces earlier settings of the same kind and
keeps the app's own flags, so a test can override a shared setup.

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func launchMirroredLargeText() -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = ["-UITesting"]
    app.configureLocale(language: "ar", locale: "ar_EG")
    app.configureLayoutDirection(.rightToLeft)
    app.configureContentSizeCategory(.accessibilityExtraLarge)
    app.configureTimeZone(TimeZone(identifier: "Africa/Cairo") ?? .gmt)
    app.configureEnvironment(["API_HOST": "api.example.test"])
    app.launch()
    return app
}
```

``XCUIAutomation/XCUIApplication/configureLayoutDirection(_:)`` mirrors the layout without translating the app, which checks
right-to-left support before strings are localized. ``XCUIAutomation/XCUIApplication/configureTimeZone(_:)`` sets the `TZ`
environment variable, which Foundation reads for the app's current time zone. These settings affect the
app only: system prompts and other processes keep the device's.

### Record what went wrong

``XCUIAutomation/XCUIApplication/attachDiagnosticsIfFailed(_:named:)`` in `tearDown` attaches a screenshot and the accessibility
hierarchy to a failed test, and costs a passing one nothing.
``XCUIAutomation/XCUIApplication/attachDiagnostics(named:lifetime:)`` attaches them anywhere, and
``XCUIAutomation/XCUIElement/attachScreenshot(named:lifetime:)`` captures one element.

```swift
import SwiftTestCommonsXCUI
import XCTest

final class CartUITests: XCTestCase {
    @MainActor
    override func tearDown() async throws {
        XCUIApplication().attachDiagnosticsIfFailed(self, named: "Cart")
    }
}
```
