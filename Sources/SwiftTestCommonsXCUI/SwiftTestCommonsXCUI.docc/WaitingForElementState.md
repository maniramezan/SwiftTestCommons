# Waiting for element state

Wait for the state an interaction needs, and ask about elements that may not appear.

## Overview

An element can exist before the feature behind it is ready. Wait for the state the next step needs:
hittable before a tap, a label or value after an action.

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func submitWhenReady(in app: XCUIApplication) {
    guard app.buttons["submit"].tapWhenHittable(timeout: .seconds(5), named: "Submit") else { return }
    app.staticTexts["status"].waitForLabel(.hasPrefix("Order"), timeout: .seconds(10), named: "Status")
}
```

A wait looks at once, again after 50 milliseconds, and then at growing pauses of up to a quarter second.
A look that starts before the deadline decides the result even when the query is slow to answer, so a
loaded simulator does not turn a condition that already holds into a timeout. Each wait returns whether
it was met and fails the test when it was not. Use the result to stop steps that depend on it.

### Combine conditions

``XCUIAutomation/XCUIElement/wait(for:timeout:answering:lookFirst:named:file:line:)`` takes any ``ElementCondition``; the named waits are shorthand for it. A look
reads all of an element's attributes from one snapshot, so a combined condition costs no more than a
single one. ``TextMatch`` compares labels, values, titles, and placeholders. A string literal is an
exact match.

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func waitForDownload(in app: XCUIApplication) throws {
    let progress = app.progressIndicators["download"]
    let started: ElementCondition = .all([.enabled, .value(.differs(from: "0%"))])
    progress.wait(for: started, timeout: .seconds(5), named: "Download")
    progress.wait(for: .value(try .regex("[5-9][0-9]%|100%")), timeout: .seconds(30), named: "Download")
}
```

### Ask without failing

``XCUIAutomation/XCUIElement/satisfies(_:within:answering:lookFirst:)`` waits the same way but does not fail the test, for
things that show only sometimes. A `.zero` timeout looks once.

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func dismissBannerIfShown(in app: XCUIApplication) {
    let close = app.buttons["banner.close"]
    if close.satisfies(.hittable, within: .seconds(1)) {
        close.tap()
    }
}
```

### Wait for something to come on screen

``XCUIAutomation/XCUIElement/waitToBeOnScreen(in:timeout:answering:lookFirst:named:file:line:)`` waits until part of an
element's frame is inside the app's frame and inside every container that holds it. Unlike hittability, it does not
matter whether something covers the element, so it also works for a plain container that never takes a tap. An
element scrolled out of its list is not on screen, even when its frame is still within the screen. A failure gives
the frames that decided it.

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func checkSummaryIsShown(in app: XCUIApplication) {
    app.otherElements["summary"].waitToBeOnScreen(in: app, timeout: .seconds(5), named: "Summary")
    if app.staticTexts["tip"].satisfies(.onScreen(in: app), within: .seconds(1)) {
        app.buttons["tip.close"].tapWhenHittable(timeout: .seconds(5), named: "Close tip")
    }
}
```

A modal sheet is an exception to covering: XCTest leaves the screen behind it out of the app's snapshot, so elements
there are not on screen. The wait is not available on macOS or Mac Catalyst.

The element is matched to the app's snapshot by its frame as well as its identity, so an element that is moving is not
on screen until it settles.

### Wait for one of several screens

``XCUIAutomation/XCUIElement/waitForAny(_:toBe:timeout:answering:lookFirst:named:file:line:)`` returns whichever element got there first.

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func finishOnboarding(in app: XCUIApplication) {
    let skip = app.buttons["skip"]
    let home = app.navigationBars["Home"]
    let next = XCUIElement.waitForAny([home, skip], toBe: .hittable, timeout: .seconds(10), named: "Next screen")
    if next == skip {
        skip.tap()
    }
}
```

### Count elements and selections

``XCUIAutomation/XCUIElementQuery/waitForCount(_:timeout:answering:lookFirst:named:file:line:)`` waits for an exact number of matches, and
``XCUIAutomation/XCUIElementQuery/waitForCount(in:timeout:answering:lookFirst:named:file:line:)`` for a range such as `1...`.
``XCUIAutomation/XCUIElementQuery/waitForSelectedCount(_:timeout:answering:lookFirst:named:file:line:)`` counts the selected ones. It needs at least one match, so
expecting none selected cannot pass on a screen that has not loaded. Name only the selectable items in
the query, by type and identifier.

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func selectTwoFilters(in app: XCUIApplication) {
    let filters = app.buttons.matching(identifier: "filter")
    filters.waitForCount(in: 2..., timeout: .seconds(5), named: "Filters")
    filters.element(boundBy: 0).tap()
    filters.element(boundBy: 1).tap()
    filters.waitForSelectedCount(2, timeout: .seconds(5), named: "Filters")
}
```

When a query should have one visible match, ``XCUIAutomation/XCUIElementQuery/waitForUniqueHittable(timeout:answering:lookFirst:named:file:line:)`` returns it, and its
failure says whether there were none or several.

### Wait for movement to stop

``XCUIAutomation/XCUIElement/waitForStableFrame(quietPeriod:includingContent:timeout:answering:lookFirst:named:file:line:)`` waits until an element's frame has
stayed the same for a quiet period, before reading frames or tapping something that slides in.

### Keep failure locations in wrappers

Helpers report failures where they are called. A page object's own method should take `file` and `line`
and pass them on. Inside an `XCUIElement` or `XCUIApplication` extension the waits are plain methods.

```swift
import SwiftTestCommonsXCUI
import XCTest

extension XCUIApplication {
    @discardableResult
    func openSettings(file: StaticString = #filePath, line: UInt = #line) -> Bool {
        buttons["settings"].tapWhenHittable(timeout: .seconds(5), named: "Settings", file: file, line: line)
    }
}
```
