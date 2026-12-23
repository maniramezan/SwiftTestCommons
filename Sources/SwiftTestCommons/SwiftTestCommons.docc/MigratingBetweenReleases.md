# Migrating between releases

Update your tests for the breaking changes in 0.9 and 0.10.

## Overview

Start from the release you use now. From 0.8, apply both parts; the second one renames the modules. Every
"after" example shows the API of 0.10, so you can go straight to it.

Before 1.0 a minor release can contain breaking changes. Pin the package with `.upToNextMinor(from:)`.

## From 0.8 to 0.9

### Create stubbed sessions from outcomes

Use ``withStubbedURLSession(outcomes:exhaustion:configuration:isolation:_:)``, which ends the stub for you.
Creating a ``StubbedURLSession`` yourself is now asynchronous, because it waits for a free slot, and
`fallback` became an ``ExhaustionPolicy``. A handler returns a ``StubOutcome`` instead of a `StubResponse`.

Before:

```text
let stub = try StubbedURLSession(responses: [.json("[]")], fallback: .text("busy", statusCode: 503))
defer { stub.invalidate() }
let (data, _) = try await stub.session.data(from: url)
```

After:

```swift
import Foundation
import SwiftTestCommons

func loadItems(from url: URL) async throws -> Data {
    try await withStubbedURLSession(
        outcomes: [.json("[]")], exhaustion: .fallback(.text("busy", statusCode: 503))
    ) { stub in
        try await stub.session.data(from: url).0
    }
}
```

Without a policy, a request after the last outcome no longer fails with `URLError.resourceUnavailable`. It
fails with an error that is not a `URLError`, and is listed in ``StubbedURLSession/unexpectedRequests``.

### Read recorded calls without await

``CallRecorder`` is a class instead of an actor, so a synchronous callback can record a call.

| 0.8 | Now |
|---|---|
| `await recorder.values()` | ``CallRecorder/calls`` |
| `await recorder.lastValue()` | ``CallRecorder/lastCall`` |
| `await recorder.count` | ``CallRecorder/callCount`` |
| `waitForCount(_:timeout:)` | ``CallRecorder/waitForCalls(_:timeout:)`` |

Before:

```text
await recorder.record("save")
let calls = await recorder.values()
```

After:

```swift
import SwiftTestCommons

func recordSave(in recorder: CallRecorder<String>) -> [String] {
    recorder.record("save")
    return recorder.calls
}
```

### Rename the members of ScriptedResponder

``ScriptedResponder`` is a class too, and counts requests instead of calls.

| 0.8 | Now |
|---|---|
| `init(_:fallback:)` | ``ScriptedResponder/init(_:exhaustion:)`` |
| `await responder.hold(call: 0)` | ``ScriptedResponder/hold(requestAt:)`` |
| `await responder.callCount` | ``ScriptedResponder/requestCount`` |
| `waitForCalls(_:timeout:)` | ``ScriptedResponder/waitForRequests(_:timeout:)`` |

Before:

```text
let responder = ScriptedResponder<String, Int>([.success(1)], fallback: .success(0))
let gate = await responder.hold(call: 0)
```

After:

```swift
import SwiftTestCommons

let responder = ScriptedResponder<String, Int>([.success(1)], exhaustion: .returning(0))
let gate = responder.hold(requestAt: 0)
```

For a `.failure` fallback, use ``ExhaustionPolicy/throwing(_:)``.

### Catch one error for every exhausted script

``ScriptExhausted`` replaces `ScriptedValues.Exhausted` and `ScriptedResponder.Exhausted`, and
``ExhaustionPolicy`` replaces `ScriptedValues.Exhaustion`. The policy's cases keep their names.

Before:

```text
var script = ScriptedValues([1])
_ = try script.next()
#expect(throws: ScriptedValues<Int>.Exhausted.self) { try script.next() }
```

After:

```swift
import SwiftTestCommons
import Testing

@Test func scriptEndsAfterOneValue() throws {
    var script = ScriptedValues([1])
    _ = try script.next()
    #expect(throws: ScriptExhausted(scriptedCount: 1, callIndex: 1)) { try script.next() }
}
```

### Compare rows and columns

`verticallyAligned` became ``FrameGeometry/sharesRow(_:_:tolerance:)``, and `horizontallyAligned` became
``FrameGeometry/sharesColumn(_:_:tolerance:)``. Row and column tolerances are now inclusive, also in
``ReadingOrder``: frames whose centers are exactly the tolerance apart match, and a tolerance of zero
accepts equal centers.

Before:

```text
let sameRow = FrameGeometry.verticallyAligned(first, second)
let sameColumn = FrameGeometry.horizontallyAligned(first, second)
```

After:

```swift
import CoreGraphics
import SwiftTestCommons

func alignment(of first: CGRect, and second: CGRect) -> (sameRow: Bool, sameColumn: Bool) {
    (FrameGeometry.sharesRow(first, second), FrameGeometry.sharesColumn(first, second))
}
```

### Handle rendering errors

Rendering and comparing throw a `RenderingError` instead of returning `nil` or `false`. Remove the
unwrapping, and let the test throw. This also applies to `RenderComparison` and to
`HostedView.init(_:fittingWidth:visible:scale:appearance:)`, which was a failable initializer.

Before:

```text
let png = try #require(ViewRendering.pngData(rendering: Text("New"), size: size))
```

After:

```swift
import SwiftUI
import SwiftTestCommonsUI

@MainActor
func renderBadge(size: CGSize) throws -> Data {
    try ViewRendering.pngData(rendering: Text("New"), size: size)
}
```

### Compare frames of hosted views

`withHostedView` is a function instead of a static method of `HostedView`. `waitForStableRender` returns
the settled `RenderedFrame` instead of a Boolean, and throws when the view does not settle. By default it
needs three samples, all identical, instead of eight samples that end in four identical ones.
`rendersDifferently(from:)`, which took PNG data, is replaced by comparing frames.

Before:

```text
let changed = try HostedView.withHostedView(Text("New"), size: size) { hosted in
    #expect(hosted.waitForStableRender())
    return hosted.rendersDifferently(from: blankPNG)
}
```

After:

```swift
import SwiftUI
import SwiftTestCommonsUI

@MainActor
func badgeDiffers(from blank: RenderedFrame, size: CGSize) throws -> Bool {
    try withHostedView(Text("New"), size: size) { hosted in
        try hosted.waitForStableRender() != blank
    }
}
```

### Set the appearance and content of a hosted view

`RenderAppearance` replaces `HostedAppearance`. `HostedView.hosting` is gone: use `view` for the platform
view, and assign `content` to replace the SwiftUI view.

Before:

```text
let hosted = HostedView(Text("Old"), size: size, appearance: HostedAppearance(colorScheme: .dark))
hosted.hosting.rootView = Text("New")
```

After:

```swift
import SwiftUI
import SwiftTestCommonsUI

@MainActor
func renderUpdatedText(size: CGSize) throws -> RenderedFrame {
    let hosted = HostedView(Text("Old"), size: size, appearance: RenderAppearance(colorScheme: .dark))
    defer { hosted.close() }
    hosted.content = Text("New")
    return try hosted.waitForStableRender()
}
```

### Call UI test waits on the element

The global functions of the UI test product are now methods on XCTest's types. Timeouts are `Duration`
values, and every wait needs one.

| 0.8 | Now, on an element or query |
|---|---|
| `waitForExistence(_:timeout:)` | `waitToExist(timeout:)` |
| `waitForAbsence(_:timeout:)` | `waitToDisappear(timeout:)` |
| `waitForHittability(_:timeout:)` | `waitToBeHittable(timeout:)` |
| `waitForEnabled(_:timeout:)` | `waitToBeEnabled(timeout:)` |
| `waitForSelection(_:timeout:)` | `waitToBeSelected(timeout:)` |
| `waitForFocus(_:timeout:)` | `waitToBeFocused(timeout:)` |
| `waitForLabel(_:on:timeout:)` | `waitForLabel(_:timeout:)` |
| `waitForLabelContaining(_:on:timeout:)` | `waitForLabel(.contains(_:), timeout:)` |
| `waitForValue(_:on:timeout:)` | `waitForValue(_:timeout:)` |
| `waitForValueContaining(_:on:timeout:)` | `waitForValue(.contains(_:), timeout:)` |
| `waitForCount(_:of:timeout:)` | `waitForCount(_:timeout:)` |
| `waitForSelectedCount(_:expected:timeout:)` | `waitForSelectedCount(_:timeout:)` |

Before:

```text
waitForHittability(app.buttons["pay"], timeout: 5)
waitForLabelContaining("Paid", on: app.staticTexts["status"], timeout: 10)
waitForSelectedCount(app.buttons.matching(identifier: "address"), expected: 1, timeout: 5)
```

After:

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func waitForPayment(in app: XCUIApplication) {
    app.buttons["pay"].waitToBeHittable(timeout: .seconds(5))
    app.staticTexts["status"].waitForLabel(.contains("Paid"), timeout: .seconds(10))
    app.buttons.matching(identifier: "address").waitForSelectedCount(1, timeout: .seconds(5))
}
```

### Find the only hittable match

`uniqueHittableElement(in:)` became `waitForUniqueHittable(timeout:)` on the query. It also fails the test
when nothing matches in time. To look once without failing, use `hittableMatch()`.

Before:

```text
let close = uniqueHittableElement(in: app.buttons.matching(identifier: "close"))
```

After:

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func closeButton(in app: XCUIApplication) -> XCUIElement? {
    app.buttons.matching(identifier: "close").waitForUniqueHittable(timeout: .seconds(5))
}
```

### Type and dismiss the keyboard with methods

`replaceText` and `textInput` are methods of the element and the query. `waitForKeyboard`,
`dismissKeyboard`, and the `isKeyboardShown` property belong to the application.

Before:

```text
let field = textInput(in: app.descendants(matching: .any).matching(identifier: "search"), timeout: 5)
replaceText(in: field, with: "coffee", timeout: 10)
dismissKeyboard(in: app, by: .returnKey(), timeout: 5)
```

After:

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func searchForCoffee(in app: XCUIApplication) {
    let field = app.descendants(matching: .any).matching(identifier: "search").textInput(timeout: .seconds(5))
    field.replaceText(with: "coffee", timeout: .seconds(10))
    app.dismissKeyboard(by: .returnKey(), timeout: .seconds(5))
}
```

### Name the side to scroll into view

`scroll(revealing:until:maxAttempts:by:in:)` replaces the six scroll methods. Its `scrollToHittable` form
also fails the test when the element stays out of reach.

| 0.8 | `revealing:` | `by:` |
|---|---|---|
| `scrollVerticallyUntilHittable(_:maxAttempts:)` | `.below` | the default, `.drag` |
| `scrollVerticallyUntilHittable(_:maxAttempts:revealingAbove: true)` | `.above` | the default, `.drag` |
| `scrollHorizontallyUntilHittable(_:maxAttempts:direction:)` | `.after(direction)` | the default, `.drag` |
| `scrollUpUntilHittable(_:maxAttempts:)` | `.below` | `.swipe(.default)` |
| `scrollDownUntilHittable(_:maxAttempts:)` | `.above` | `.swipe(.default)` |
| `scrollLeftUntilHittable(_:maxAttempts:)` | `.after(.leftToRight)` | `.swipe(.default)` |
| `scrollRightUntilHittable(_:maxAttempts:)` | `.before(.leftToRight)` | `.swipe(.default)` |

Before:

```text
let list = app.collectionViews["orders"]
XCTAssertTrue(list.scrollUpUntilHittable(app.staticTexts["order-40"], maxAttempts: 20))
```

After:

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func revealLastOrder(in app: XCUIApplication) -> Bool {
    app.collectionViews["orders"].scroll(
        revealing: .below, until: app.staticTexts["order-40"], maxAttempts: 20, by: .swipe(.default))
}
```

### Configure the application before launch

The `configure…` functions are methods of the application. The text size is a `UIContentSizeCategory`
instead of a string.

Before:

```text
configureLocale(of: app, language: "ar", locale: "ar_EG")
configureLayoutDirection(of: app, .rightToLeft)
configureContentSizeCategory(of: app, "UICTContentSizeCategoryAccessibilityXL")
```

After:

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func configure(_ app: XCUIApplication) {
    app.configureLocale(language: "ar", locale: "ar_EG")
    app.configureLayoutDirection(.rightToLeft)
    app.configureContentSizeCategory(.accessibilityExtraLarge)
}
```

### Describe system prompts with text matches

A prompt takes `titles`, a list of `TextMatch` values, instead of `titlePrefixes`.
Prefixes ignored case, so pass `caseInsensitive: true` to keep that.
`answerSystemPrompts(_:)` and `waitAnsweringSystemPrompts` are methods of the application, and the closure
of the latter receives a `Duration`.

Before:

```text
let prompt = SystemPrompt(
    name: "Rating", ownerBundleIdentifier: "com.example.prompts",
    titlePrefixes: ["Enjoying"], buttonLabels: ["Not Now"])
answerSystemPrompts([prompt])
```

After:

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func dismissRating(in app: XCUIApplication) {
    let prompt = SystemPrompt(
        name: "Rating", ownerBundleIdentifier: "com.example.prompts",
        titles: [.hasPrefix("Enjoying", caseInsensitive: true)], buttonLabels: ["Not Now"])
    app.answerSystemPrompts([prompt])
}
```

### Pass reading order as a list

`XCTAssertReadingOrder` takes frames or elements in logical order. The form with `first` and `second` is
gone, and the label is the `named` argument.

Before:

```text
XCTAssertReadingOrder(first: back.frame, second: share.frame, direction: .leftToRight, "Toolbar")
```

After:

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func checkToolbarOrder(back: XCUIElement, share: XCUIElement) {
    XCTAssertReadingOrder([back, share], direction: .leftToRight, named: "Toolbar")
}
```

### Attach diagnostics from the application

`attachDiagnostics` is a method of the application and attaches to the running test. Its default name
is `Diagnostics` instead of `Failure`.

Before:

```text
attachDiagnostics(of: app, to: self, named: "Cart")
```

After:

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func attachCartDiagnostics(of app: XCUIApplication) {
    app.attachDiagnostics(named: "Cart")
}
```

## From 0.9 to 0.10

### Rename the modules

Every product and module has the package's name as its prefix. The repository URL stays the same. In Xcode,
also replace the products in each target's linked libraries.

| 0.9 | 0.10 |
|---|---|
| `TestCommons` | `SwiftTestCommons` |
| `TestCommonsUI` | `SwiftTestCommonsUI` |
| `TestCommonsXCUI` | `SwiftTestCommonsXCUI` |

Before:

```text
.product(name: "TestCommons", package: "SwiftTestCommons")

import TestCommons
```

After, in the manifest:

```swift
dependencies: [
    .package(url: "https://github.com/maniramezan/SwiftTestCommons", .upToNextMinor(from: "0.10.0")),
],
targets: [
    .testTarget(
        name: "AppTests",
        dependencies: [.product(name: "SwiftTestCommons", package: "SwiftTestCommons")]
    ),
]
```

After, in the tests:

```swift
import SwiftTestCommons
```

### Use the shorter argument names

| 0.9 | 0.10 |
|---|---|
| `maximumDifferingFraction:` | `maxDifferingFraction:` |
| `minimumFrames:` | `minFrames:` |
| `waitingForRouteUpTo:` | `waitingForSlotUpTo:` |
| `StubbedURLSession.maximumConcurrentSessions` | ``StubbedURLSession/maxConcurrentSessions`` |

Before:

```text
try hosted.waitForStableRender(minimumFrames: 10)
try hosted.matches(reference, maximumDifferingFraction: 0.001)
```

After:

```swift
import SwiftUI
import SwiftTestCommonsUI

@MainActor
func settledViewMatches(_ reference: RenderedFrame, in hosted: HostedView<Text>) throws -> Bool {
    try hosted.waitForStableRender(minFrames: 10)
    return try hosted.matches(reference, maxDifferingFraction: 0.001)
}
```

### Negate matches to check for a difference

`HostedView.rendersDifferently(from:)` is gone. `matches` compares pixels exactly by default, and also
throws when the frame sizes differ.

Before:

```text
let changed = try hosted.rendersDifferently(from: reference)
```

After:

```swift
import SwiftUI
import SwiftTestCommonsUI

@MainActor
func hasChanged(_ hosted: HostedView<Text>, from reference: RenderedFrame) throws -> Bool {
    try !hosted.matches(reference)
}
```

### Catch CancellationError from rendering waits

`RenderingError.cancelled` is gone. A cancelled asynchronous `waitForStableRender` throws
`CancellationError`, like every other wait, so its errors are no longer typed as `RenderingError`.

Before:

```text
do {
    try await hosted.waitForStableRender()
} catch .cancelled {
    return
}
```

After:

```swift
import SwiftUI
import SwiftTestCommonsUI

@MainActor
func settleUnlessCancelled(_ hosted: HostedView<Text>) async throws {
    do {
        try await hosted.waitForStableRender()
    } catch is CancellationError {
        return
    }
}
```

### Create responses with StubOutcome

The `json`, `text`, `data`, `chunks`, and `empty` factories of ``StubResponse`` are gone. ``StubOutcome`` has
the same ones, and they now accept `headers`. To build a ``StubResponse``, use its initializers.

Before:

```text
let outcome = StubOutcome.response(.json("[]", statusCode: 201))
```

After:

```swift
import SwiftTestCommons

let outcome = StubOutcome.json("[]", statusCode: 201, headers: ["ETag": "1"])
```

### Check rows with FrameGeometry

`ReadingOrder.sharesRow` was a second name for ``FrameGeometry/sharesRow(_:_:tolerance:)``.

Before:

```text
let sameRow = ReadingOrder.sharesRow(first, second)
```

After:

```swift
import CoreGraphics
import SwiftTestCommons

func isSameRow(_ first: CGRect, _ second: CGRect) -> Bool {
    FrameGeometry.sharesRow(first, second)
}
```

### Expect only ScriptExhausted from a script

``ScriptedValues/next()`` declares that it throws only ``ScriptExhausted``, so a `catch` needs no cast.

Before:

```text
do {
    return try script.next()
} catch let error as ScriptExhausted {
    return -error.callIndex
}
```

After:

```swift
import SwiftTestCommons

func nextValue(of script: inout ScriptedValues<Int>) -> Int {
    do {
        return try script.next()
    } catch {
        return -error.callIndex
    }
}
```

### Expect credentials to stop at a redirect

A request that follows ``StubOutcome/redirect(to:statusCode:)`` used to keep every header. It now loses
`Authorization` and `Proxy-Authorization` always, and `Cookie` and `Origin` when the scheme, host, or port
changes. A 303 redirect also turns `HEAD` into `GET`, and status codes that clients do not follow, such as
300 and 304, arrive as the response.

Before:

```text
#expect(stub.lastRequest?.value(forHTTPHeaderField: "Authorization") == "Bearer token")
```

After:

```swift
import Foundation
import SwiftTestCommons
import Testing

@Test func redirectDropsTheToken() async throws {
    let url = try #require(URL(string: "https://example.test/items"))
    let target = try #require(URL(string: "https://api.example.test/items"))
    try await withStubbedURLSession(outcomes: [.redirect(to: target), .json("[]")]) { stub in
        var request = URLRequest(url: url)
        request.setValue("Bearer token", forHTTPHeaderField: "Authorization")
        _ = try await stub.session.data(for: request)
        #expect(stub.lastRequest?.value(forHTTPHeaderField: "Authorization") == nil)
    }
}
```

### Keep fixture links inside the root

``FixtureDirectory`` and ``TemporaryDirectory`` now reject a symbolic link that leads out of the root even
when nothing exists at its destination, and a path that leaves the root and comes back. Each lookup follows
the root's current destination, so a root that is a link can be pointed at another folder during a test.

Before, a fixture directory that had already been created could keep reading the first folder:

```text
let fixtures = FixtureDirectory(root: link)
// Point `link` at another folder, then create a new value to read from it.
let updated = FixtureDirectory(root: link)
```

After:

```swift
import Foundation
import SwiftTestCommons

func readAfterRetargeting(_ link: URL, to folder: URL) throws -> String {
    let fixtures = FixtureDirectory(root: link)
    try FileManager.default.removeItem(at: link)
    try FileManager.default.createSymbolicLink(at: link, withDestinationURL: folder)
    return try fixtures.text(named: "item.txt")
}
```

### Check the result of scrolls that do not fail

`scroll(revealing:until:maxAttempts:by:in:)`, `scrollToEdge(_:maxAttempts:in:)`, `pullToRefresh(in:)`,
`moveFocus(to:pressing:maxPresses:)`, and `rotateDigitalCrown(by:until:within:maxAttempts:)` do not fail the
test when they fall short, so the compiler now warns when their result is not used. Assert it, or call
`scrollToHittable`, whose failure message says why the scroll ended.

Before:

```text
list.scroll(revealing: .below, until: order, maxAttempts: 20)
list.scrollToEdge(.above, maxAttempts: 10)
```

After:

```swift
import SwiftTestCommonsXCUI
import XCTest

@MainActor
func revealOrderAndReturn(_ order: XCUIElement, in list: XCUIElement) {
    list.scrollToHittable(order, revealing: .below, maxAttempts: 20, named: "Order")
    XCTAssertTrue(list.scrollToEdge(.above, maxAttempts: 10))
}
```

### Expect drags to avoid bottom bars and short regions

Drags now also stay clear of toolbars and tab bars, and use the space under a floating keyboard when it is
the larger. A vertical drag needs at least 44 visible points of height, and a horizontal one 44 of width;
with less, the scroll ends at once instead of making drags that move nothing. Failure messages changed, so
update any `XCTExpectFailure` that matches them:

| 0.9 | 0.10 |
|---|---|
| `Pay was not hittable after 10 scroll gestures.` | `Pay was not hittable after 10 of 10 allowed scroll gestures.` |
