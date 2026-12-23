# ``SwiftTestCommonsXCUI``

Waits, bounded interactions, and assertions for XCTest UI test targets.

## Overview

Link this product into UI test targets only. It adds methods to XCTest's own types: waits and
interactions to `XCUIElement`, counts to `XCUIElementQuery`, the keyboard, launch configuration, and
lifecycle to `XCUIApplication`, and device state to `XCUIDevice`. Assertions without one receiver are
functions named `XCTAssert…`.

```swift
import SwiftTestCommonsXCUI
import XCTest

final class CheckoutUITests: XCTestCase {
    @MainActor
    func testPaying() {
        let app = XCUIApplication()
        app.launch()
        app.buttons["pay"].tapWhenHittable(timeout: .seconds(10), named: "Pay")
        app.staticTexts["status"].waitForLabel("Paid", timeout: .seconds(5))
    }
}
```

### Shared rules

- Every timeout is a `Duration` the caller chooses; none has a default. It bounds the whole call,
  however many steps the call takes. Only answering a system prompt restarts it, once.
- A helper that takes `file` and `line` fails the test when it returns `false` or `nil`. The others only
  answer: ``XCUIAutomation/XCUIElement/satisfies(_:within:answering:lookFirst:)`` asks about a state, and
  ``XCUIAutomation/XCUIElement/scroll(revealing:until:maxAttempts:by:in:)`` scrolls. The
  compiler warns when the result of a scroll that only answers is not used.
- Failures are reported at the caller. A wrapper should accept and forward `file` and `line`.
- Everything runs on the main actor.

### Supported platforms

iOS and iPadOS 18, Mac Catalyst 18, macOS 15, tvOS 18, visionOS 2, and watchOS 11, with Swift 6
language mode. Each symbol names the platforms it is missing on:

- tvOS has no touch gestures. Move focus with `XCUIRemote.moveFocus(to:pressing:maxPresses:)`, which
  exists only there.
- The software keyboard helpers are for iOS, iPadOS, Mac Catalyst, and visionOS.
- watchOS builds, but no test in this package runs there. It has no text entry helpers, permission
  reset, or device appearance.
- System prompts such as ``SystemPrompt/savePassword`` exist on iOS and iPadOS only.

## Topics

### Guides

- <doc:WaitingForElementState>
- <doc:AnsweringSystemPrompts>
- <doc:ScrollingToElements>
- <doc:EnteringText>
- <doc:CheckingLayout>
- <doc:ConfiguringUITestLaunches>
- <doc:DrivingTheAppAndDevice>

### Existence and state

- ``ElementCondition``
- ``HittableMatch``

### Labels and values

- ``TextMatch``

### System prompts

- ``SystemPrompt``

### Text input and keyboard

- ``KeyboardDismissal``

### Scrolling

- ``ScrollReveal``
- ``ScrollGesture``

### Layout

- ``XCTAssertReadingOrder(_:direction:rowTolerance:named:file:line:)-([CGRect],_,_,_,_,_)``
- ``XCTAssertReadingOrder(_:direction:rowTolerance:named:file:line:)-([XCUIElement],_,_,_,_,_)``
- ``XCTAssertContained(_:in:tolerance:named:file:line:)-(CGRect,_,_,_,_,_)``
- ``XCTAssertContained(_:in:tolerance:named:file:line:)-(XCUIElement,_,_,_,_,_)``
- ``XCTAssertNoOverlap(_:named:file:line:)-([CGRect],_,_,_)``
- ``XCTAssertNoOverlap(_:named:file:line:)-([XCUIElement],_,_,_)``
- ``XCTAssertAligned(_:along:tolerance:named:file:line:)-([CGRect],_,_,_,_,_)``
- ``XCTAssertAligned(_:along:tolerance:named:file:line:)-([XCUIElement],_,_,_,_,_)``
- ``FrameAlignment``

### Accessibility

- ``XCTAssertAccessibilityAudit(of:for:exempting:named:file:line:)``
- ``AccessibilityAuditExemption``

### Extended types

- ``SwiftTestCommonsXCUI/XCUIAutomation``
