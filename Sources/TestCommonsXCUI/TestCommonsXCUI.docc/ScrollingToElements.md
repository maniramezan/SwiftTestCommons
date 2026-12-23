# Scrolling to elements

Bring an element into view with a bounded number of gestures.

## Overview

Call ``XCUIAutomation/XCUIElement/scrollToHittable(_:revealing:maxAttempts:by:in:named:file:line:)`` on the scroll container that
holds the element. It checks the element before each gesture and after the last, and fails the test when
the element is not hittable by then. ``XCUIAutomation/XCUIElement/scroll(revealing:until:maxAttempts:by:in:)`` does the same
without failing the test.

```swift
import TestCommonsXCUI
import XCTest

@MainActor
func openLastOrder(in app: XCUIApplication) {
    let list = app.collectionViews["orders"]
    let order = app.staticTexts["order-40"]
    guard list.scrollToHittable(order, revealing: .below, maxAttempts: 20, named: "Order 40") else { return }
    order.tap()
}
```

### Choose where to look

``ScrollReveal`` names the side of the content to bring into view, not the way a finger moves. For
horizontal content, give the reading direction: the next page of a right-to-left carousel lies on the
left.

```swift
import TestCommonsXCUI
import XCTest

@MainActor
func revealLastPage(in app: XCUIApplication, direction: ReadingDirection) -> Bool {
    app.scrollViews["pages"].scroll(
        revealing: .after(direction), until: app.staticTexts["page-12"], maxAttempts: 20)
}
```

### Choose a gesture

- ``ScrollGesture/drag``, the default, moves at most two thirds of the visible area and stops without
  momentum, so it passes no target. It goes toward the target once its frame is known and turns back at
  the end of the content. It stays inside the window, below a navigation bar, and above the keyboard with
  its accessory view and typing suggestions. Little stays visible above a keyboard in landscape, so allow
  more attempts there. Give the target a unique accessibility identifier.
- ``ScrollGesture/swipe(_:)`` covers long content in fewer steps, but can carry a small target past the
  viewport. Pass `.slow` for shorter steps.
- ``ScrollGesture/wheel`` turns the scroll wheel, on macOS and wherever a pointer is supported.

With drags the receiver can be the application, as for a layout with several panes: each drag is made in
the smallest scroll container that holds the target. An element that a lazy list has not created yet has
no known container, so call the list itself then.

Pass `in: app` when the application was launched by bundle identifier, so the window, keyboard,
and navigation bar frames come from it.

### Reach an end, or refresh

``XCUIAutomation/XCUIElement/scrollToEdge(_:maxAttempts:in:)`` drags fast until nothing moves, and ``XCUIAutomation/XCUIElement/pullToRefresh(in:)`` pulls
the content down from the top.

```swift
import TestCommonsXCUI
import XCTest

@MainActor
func refreshInbox(in app: XCUIApplication) {
    let inbox = app.collectionViews["inbox"]
    XCTAssertTrue(inbox.scrollToEdge(.above, maxAttempts: 10))
    XCTAssertTrue(inbox.pullToRefresh())
    app.staticTexts["new-message"].waitToExist(timeout: .seconds(10), named: "New message")
}
```
