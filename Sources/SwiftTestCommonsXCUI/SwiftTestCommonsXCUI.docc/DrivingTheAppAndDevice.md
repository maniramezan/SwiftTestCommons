# Driving the app, the device, and controls

Move the app through its lifecycle, change device state safely, and set controls to a value.

## Overview

### Relaunch and background the app

``XCUIAutomation/XCUIApplication/relaunch(timeout:answering:lookFirst:named:file:line:)`` checks what the app restores.
``XCUIAutomation/XCUIApplication/sendToBackground(thenReactivate:timeout:answering:lookFirst:named:file:line:)`` presses the Home button, and can bring the app back.

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func checkDraftSurvives(in app: XCUIApplication) {
    app.textFields["title"].replaceText(with: "Draft", timeout: .seconds(10), named: "Title")
    app.sendToBackground(thenReactivate: true, timeout: .seconds(10))
    app.relaunch(timeout: .seconds(20))
    app.textFields["title"].waitForValue("Draft", timeout: .seconds(10), named: "Title")
}
```

### Change the device and restore it

Appearance and orientation belong to the device, so a change outlives the test. The scoped methods restore
them when the closure ends or throws. Each has a version for asynchronous work.

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func checkDarkLandscape(in app: XCUIApplication) {
    XCUIDevice.shared.withAppearance(.dark) {
        XCUIDevice.shared.withOrientation(.landscapeLeft) {
            _ = app.buttons["play"].waitToBeHittable(timeout: .seconds(5), named: "Play")
        }
    }
}
```

### Set controls

These read the control back and try again until it reports the value or the timeout passes.

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func configureAlarm(in app: XCUIApplication) {
    app.switches["repeat"].setSwitch(on: true, timeout: .seconds(5), named: "Repeat")
    app.sliders["volume"].adjustSlider(toNormalizedPosition: 0.8, timeout: .seconds(5), named: "Volume")
    app.pickerWheels.firstMatch.selectPickerWheelValue("Large", timeout: .seconds(5), named: "Size")
}
```

### Move focus on tvOS and turn the Digital Crown

tvOS UI tests navigate with the remote. `XCUIRemote.moveFocus(to:pressing:maxPresses:)` presses a
direction until an element has focus, at most as often as asked. It exists on tvOS only.

```swift
import SwiftTestCommonsXCUI
import XCTest

#if os(tvOS)
    @MainActor
    func openMovies(in app: XCUIApplication) {
        XCTAssertTrue(XCUIRemote.shared.moveFocus(to: app.buttons["movies"], pressing: .down, maxPresses: 5))
        XCUIRemote.shared.press(.select)
    }
#endif
```

On watchOS and visionOS, `XCUIDevice.rotateDigitalCrown(by:until:within:maxAttempts:)` rotates the Digital
Crown until an element is hittable.
