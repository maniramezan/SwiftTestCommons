# Synchronizing UI interactions

Wait for the state an interaction requires and reveal elements within a bounded swipe budget.

## Overview

### Wait for readiness

An element can exist before its underlying feature is ready. Use
``waitForEnabled(_:timeout:named:file:line:)`` when the next action requires an enabled
control. Enabled state does not guarantee that the control is hittable; scrolling
or another application-specific condition may also be necessary.

```swift
import XCTest
import TestCommonsXCUI

@MainActor
func submitWhenReady(in app: XCUIApplication) {
    let submit = app.buttons["submit"]
    guard TestCommonsXCUI.waitForEnabled(submit, timeout: 5) else {
        return
    }
    submit.tap()
}
```

``waitForExistence(_:timeout:answering:lookFirst:named:file:line:)`` checks hierarchy membership only.
``waitForValue(_:on:timeout:named:file:line:)`` compares an exact accessibility value;
``waitForValueContaining(_:on:timeout:named:file:line:)`` compares a literal substring.
Both string comparisons are case-sensitive and require existence within the same
timeout budget. They observe `value`, not `label`.

The element waits, ``waitForCount(_:of:timeout:named:file:line:)`` and the keyboard waits look
every quarter second until the condition holds or the timeout passes. A look that starts before
the deadline decides the result even when the query is slow to answer, so a loaded simulator
does not turn a condition that already holds into a timeout.

Each wait records an XCTest failure on timeout and returns a discardable `Bool`.
Use the returned flag to stop an interaction that requires a successful wait.
Ignoring it still reports the assertion failure but allows subsequent code to run.
Pass a nonnegative timeout in seconds; the package supplies no application-specific default.

### Answer system prompts while waiting

A system prompt can cover the app after an action, such as iOS's "Save Password?" sheet after a
credential form submits. Pass it to a wait with `answering:`: when a look fails, the wait answers
the prompt with a harmless button, records the answer as an activity with a screenshot, and looks
again with the whole timeout, so the total can reach about twice it. A look that succeeds returns
without looking for a prompt, so wait for something the prompt covers, such as the next control
becoming hittable. Use `lookFirst` right after a form submits, when evaluating an element under
the prompt can raise an error.

```swift
import XCTest
import TestCommonsXCUI

@MainActor
func signIn(in app: XCUIApplication) {
    app.buttons["sign-in"].tap()
    TestCommonsXCUI.waitForHittability(
        app.buttons["continue"], timeout: 10, answering: [.savePassword], lookFirst: true)
}
```

For any other condition, ``waitAnsweringSystemPrompts(_:timeout:lookFirst:until:)`` takes a
closure that waits for at most the seconds it is given and returns whether the condition holds.
The closure must not assert. ``answerSystemPrompts(_:)`` answers once, without waiting.
Prompts are looked for in `XCUIApplication()`, which needs the UI test target's Target Application;
describe other prompts, or another app, with ``SystemPrompt`` and ``SystemPrompt/appearing(in:)``.

### Preserve failure locations in adapters

Helpers default to `#filePath` and `#line` at the immediate call site. A local wrapper
should accept and forward both values so failures point to the test rather than the wrapper.

```swift
import XCTest
import TestCommonsXCUI

@MainActor
@discardableResult
func waitForReady(
    _ element: XCUIElement,
    file: StaticString = #filePath,
    line: UInt = #line
) -> Bool {
    TestCommonsXCUI.waitForEnabled(element, timeout: 5, file: file, line: line)
}
```

Qualifying a wait with `TestCommonsXCUI` also avoids ambiguity while local helpers
with the same names are being replaced.

### Reveal a child within a scrollable container

Scroll the container that owns the child. The scrolling helpers check existence
and hittability before each swipe and after the final swipe.

```swift
import XCTest
import TestCommonsXCUI

@MainActor
func revealAndTap(_ child: XCUIElement, in container: XCUIElement) {
    let revealed = container.scrollUpUntilHittable(child, maxAttempts: 8)
    XCTAssertTrue(revealed, "Expected the child to become hittable")
    guard revealed else {
        return
    }
    child.tap()
}
```

Use ``/TestCommonsXCUI/XCUIAutomation/XCUIElement/scrollDownUntilHittable(_:maxAttempts:velocity:)`` for content above the
viewport, and the left and right variants for horizontal content. A zero or negative budget
checks the current state without swiping. Default swipes fling several screens of content and
can skip past a small target; pass `velocity: .slow` for shorter steps, or use the drag
helpers below.
Unlike the wait helpers, scrolling returns `false` on exhaustion without recording
an assertion. Assert the returned flag when revealing the element is required.

### Check frame order

Import `TestCommons` to obtain `ReadingDirection`, and use
``XCTAssertReadingOrder(first:second:direction:_:rowTolerance:file:line:)`` with
frames in the same coordinate space. The assertion checks valid geometry, row
alignment, and strict horizontal-center order, and reports both frames on failure.
Its row tolerance is exclusive; equal horizontal centers fail in either direction.
``XCTAssertReadingOrder(_:direction:_:rowTolerance:file:line:)`` checks a whole row in
logical order and names the first offending index.

```swift
import XCTest
import TestCommons
import TestCommonsXCUI

@MainActor
func checkHorizontalOrder(_ first: XCUIElement, _ second: XCUIElement) {
    guard TestCommonsXCUI.waitForExistence(first, timeout: 5) else {
        return
    }
    guard TestCommonsXCUI.waitForExistence(second, timeout: 5) else {
        return
    }
    XCTAssertReadingOrder(
        first: first.frame, second: second.frame,
        direction: .leftToRight, "Item order", rowTolerance: 1.5
    )
}
```

### Reveal a child with short drags

For adaptive layouts with multiple panes, call
``/TestCommonsXCUI/XCUIAutomation/XCUIElement/scrollVerticallyUntilHittable(_:maxAttempts:revealingAbove:in:)``
on the application or a common ancestor of the target. Give the target a unique,
nonempty accessibility identifier. Before every drag, the helper takes one accessibility
snapshot, resolves the smallest scroll container holding the identifier, and clips gesture
points to the window and keyboard. It drags toward a target whose frame lies outside the
viewport. When the target is not materialized yet, as in a lazy list, it drags forward and
reverses once content stops moving at the end. Menu elements without an exposed scroll
container can be used directly as the receiver.

``/TestCommonsXCUI/XCUIAutomation/XCUIElement/scrollHorizontallyUntilHittable(_:maxAttempts:direction:in:)``
does the same for carousels. Pass `direction: .rightToLeft` when content after the viewport
lies to the left. Pass `in: app` to either helper when the application was launched by
bundle identifier, so window and keyboard frames come from that application.

```swift
import XCTest
import TestCommonsXCUI

@MainActor
func revealLastPage(in app: XCUIApplication) -> Bool {
    let carousel = app.scrollViews["pages"]
    return carousel.scrollHorizontallyUntilHittable(
        app.staticTexts["page-12"], maxAttempts: 20, direction: .rightToLeft, in: app)
}
```

### Wait for selection, focus, and counts

``waitForSelection(_:timeout:named:file:line:)`` waits for tabs, segments, and rows to report
selection. ``waitForFocus(_:timeout:named:file:line:)`` waits for keyboard or remote focus,
such as on macOS and tvOS. ``waitForCount(_:of:timeout:named:file:line:)`` waits for a query
to match an exact number of elements, for example after inserting a row, and reports the
count it found.

### Dismiss the software keyboard

A keyboard element can stay in the accessibility tree after the keyboard hides, so waiting for
it to disappear times out. ``isKeyboardShown(in:)`` and
``dismissKeyboard(in:by:timeout:file:line:)`` judge the keyboard by whether its frame overlaps
the app. Wait for the keyboard with ``waitForKeyboard(in:timeout:file:line:)`` after focusing a
field, since one still sliding in reads as off screen. Choose a ``KeyboardDismissal`` for the
screen: the return key submits the field, an iPhone keyboard has no hide key, and tapping an
app's own Done button changes nothing else.

```swift
import XCTest
import TestCommonsXCUI

@MainActor
func search(_ text: String, in app: XCUIApplication) -> Bool {
    let field = app.searchFields["query"]
    field.tap()
    guard waitForKeyboard(in: app, timeout: 10) else { return false }
    field.typeText(text)
    return dismissKeyboard(in: app, by: .returnKey(), timeout: 10)
}
```

These helpers are available on iOS, Mac Catalyst and visionOS. On visionOS they build, but no
test in this package runs them there.

### Count selected elements

``waitForSelectedCount(_:expected:named:timeout:file:line:)`` first waits for a candidate query
to match at least one element, then for exactly the expected number of them to be selected.
An empty candidate query fails even when zero selected elements are expected, so the check
cannot pass on a screen that has not loaded. Elements are counted as reported, with no merging
or de-duplication, so scope the query to the selectable items.

```swift
import XCTest
import TestCommonsXCUI

@MainActor
func assertNothingSelected(in app: XCUIApplication) {
    let items = app.otherElements["items.list"].descendants(matching: .any)
    waitForSelectedCount(items, expected: 0, named: "items", timeout: 5)
}
```
