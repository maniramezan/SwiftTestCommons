# Entering text and dismissing the keyboard

Type into fields, check what they hold, and close the software keyboard.

## Overview

``XCUIAutomation/XCUIElement/replaceText(with:caretOffset:in:timeout:answering:lookFirst:named:file:line:)`` clears a field, types the replacement, and waits for the
field to report it. A field showing only its placeholder counts as empty.
``XCUIAutomation/XCUIElement/clearText(caretOffset:in:timeout:answering:lookFirst:named:file:line:)`` only clears it, and ``XCUIAutomation/XCUIElement/enterText(_:caretOffset:in:timeout:answering:lookFirst:named:file:line:)``
types at the caret and keeps what is there.

A secure field reports bullets instead of its contents, so
``XCUIAutomation/XCUIElement/replaceSecureText(with:caretOffset:in:timeout:answering:lookFirst:named:file:line:)`` checks only the length.

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func fillSignIn(in app: XCUIApplication) {
    app.textFields["email"].replaceText(with: "user@example.com", timeout: .seconds(10), named: "Email")
    app.secureTextFields["password"].replaceSecureText(
        with: "test-only", timeout: .seconds(10), named: "Password")
}
```

The tap that places the caret lands near the right end of the field. For right-to-left text, pass a
`caretOffset` near the left end, such as `CGVector(dx: 0.05, dy: 0.5)`.

### Find the field behind an identifier

An identifier can name more than the field: a search bar's magnifier image carries the field's
identifier. ``XCUIAutomation/XCUIElementQuery/textInput(timeout:answering:lookFirst:)`` returns the one match that takes text.

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func search(for text: String, in app: XCUIApplication) {
    let field = app.descendants(matching: .any).matching(identifier: "search").textInput(timeout: .seconds(5))
    field.replaceText(with: text, timeout: .seconds(10), named: "Search")
    app.dismissKeyboard(by: .returnKey(), timeout: .seconds(5))
}
```

### Dismiss the software keyboard

A keyboard element can stay in the accessibility tree after the keyboard hides, so waiting for it to
disappear times out. ``XCUIAutomation/XCUIApplication/isKeyboardShown``, ``XCUIAutomation/XCUIApplication/waitForKeyboard(timeout:answering:lookFirst:file:line:)``
and ``XCUIAutomation/XCUIApplication/waitForKeyboardHidden(timeout:answering:lookFirst:file:line:)`` judge it by whether its frame
overlaps the app.

``XCUIAutomation/XCUIApplication/dismissKeyboard(by:timeout:file:line:)`` closes it and waits until it is gone. Choose the
``KeyboardDismissal`` for the screen: the return key submits the field, an iPhone keyboard has no hide
key, and tapping the app's own Done button changes nothing else. After focusing a field yourself, wait for
the keyboard first, since one still sliding in reads as off screen.

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func closeNoteKeyboard(in app: XCUIApplication) {
    app.textViews["note"].tap()
    guard app.waitForKeyboard(timeout: .seconds(5)) else { return }
    app.dismissKeyboard(by: .tapping(app.buttons["done"]), timeout: .seconds(5))
}
```

The keyboard helpers are for iOS, iPadOS, Mac Catalyst, and visionOS. On visionOS they build, but no test
in this package runs them there.
