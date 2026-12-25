# Answering system prompts

Answer the sheets and alerts the system draws over the app, as part of the wait they would block.

## Overview

A system prompt can cover the app after an action, such as "Save Password?" after a credential form
submits. Pass the prompts to expect to a wait's `answering:` parameter. While the condition is unmet, the
wait looks for a prompt about once a second, presses its button, and records the answer as an activity
with a screenshot. The first answer restarts the timeout, so the total can reach about twice it.

A condition that holds returns without looking for a prompt. So wait for something the prompt covers,
such as the next control being hittable.

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func signIn(in app: XCUIApplication) {
    app.buttons["sign-in"].tap()
    app.buttons["continue"].waitToBeHittable(
        timeout: .seconds(10), answering: [.savePassword], lookFirst: true, named: "Continue")
}
```

Pass `lookFirst: true` right after a form submits, when evaluating an element under the prompt can raise
an error. It answers a prompt that is already up before the first look, but only while the prompt's owner
runs.

### Permission alerts

A permission alert's title starts with the app's name, so ``SystemPrompt/permission(containing:pressing:)``
matches a part of it. To see the alert on every run, forget the earlier answer before launching.

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func openScanner() {
    let app = XCUIApplication()
    app.resetPermissions(for: [.camera])
    app.launch()
    app.buttons["scan"].tap()
    app.otherElements["viewfinder"].waitToBeHittable(
        timeout: .seconds(10), answering: [.permission(containing: "Access the Camera", pressing: ["Allow", "OK"])])
}
```

### Languages

Prompts follow the device's language, not the language the app launched with.
``SystemPrompt/savePassword`` knows the English titles and buttons only. For another language, describe
the prompt with that language's text, and pass only buttons that do no harm.

```swift
import SwiftTestCommonsXCUI

let savePasswordInFrench = SystemPrompt(
    name: "Save password", ownerBundleIdentifier: "com.apple.SafariViewService",
    titles: [.contains("mot de passe", caseInsensitive: true)], buttonLabels: ["Plus tard"])
```

### Other conditions and other apps

``XCUIAutomation/XCUIApplication/waitAnsweringSystemPrompts(_:timeout:probeInterval:lookFirst:until:)`` answers prompts around any
condition. It hands the closure one slice of the timeout at a time.
``XCUIAutomation/XCUIApplication/answerSystemPrompts(_:)`` answers once, without waiting.

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func waitForEitherTab(in app: XCUIApplication) -> Bool {
    app.waitAnsweringSystemPrompts([.savePassword], timeout: .seconds(10)) { slice in
        app.tabBars.buttons.firstMatch.satisfies(.any([.selected, .focused]), within: slice)
    }
}
```

A wait on an element looks for prompts in `XCUIApplication()`, which needs the UI test target's Target
Application. When the test launches an app by bundle identifier, name it with
``SystemPrompt/appearing(in:)``. A wait for ``ElementCondition/onScreen(in:)`` looks in the app it is given.
