# Checking layout and accessibility

Assert where elements are relative to each other, and audit a screen's accessibility.

## Overview

The layout assertions take elements or frames. For elements, each frame is read from one snapshot, and a
missing element fails the test. Elements that are still moving give frames that are out of date, so wait
for them to settle first.

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func checkToolbar(in app: XCUIApplication, direction: ReadingDirection) {
    let toolbar = app.toolbars.firstMatch
    guard toolbar.waitForStableFrame(timeout: .seconds(5), named: "Toolbar") else { return }
    let items = ["back", "share", "delete"].map { toolbar.buttons[$0] }
    XCTAssertReadingOrder(items, direction: direction, named: "Toolbar items")
    XCTAssertNoOverlap(items, named: "Toolbar items")
    XCTAssertAligned(items, along: .row, named: "Toolbar items")
    XCTAssertContained(items[0], in: toolbar, named: "Back button")
}
```

- Reading order takes the items in logical order. Each must share a row with the one before it, and its
  center must be further along in the direction.
- Overlap reports every overlapping pair. Items that only touch do not overlap.
- Alignment compares each item's center with the first item's: horizontal centers for a
  ``FrameAlignment/column``, vertical centers for a ``FrameAlignment/row``.
- Containment allows a tolerance on every side.

A failure names items by their index, after the group's name.

### Audit accessibility

``XCTAssertAccessibilityAudit(of:for:exempting:named:file:line:)`` runs XCTest's accessibility audit and
lists every issue in one failure, with a screenshot. Leave out known issues by type, by element, or both.

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func auditHome(in app: XCUIApplication) {
    app.navigationBars["Home"].waitToExist(timeout: .seconds(10), named: "Home")
    XCTAssertAccessibilityAudit(
        of: app, for: [.contrast, .hitRegion, .dynamicType],
        exempting: [AccessibilityAuditExemption(.contrast, identifier: "watermark")], named: "Home")
}
```
