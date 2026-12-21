# TestCommons

Shared test helpers for Swift packages, apps, and tools.

| Product | Imports | Link it into |
|---|---|---|
| `TestCommons` | Foundation, Synchronization, and CoreGraphics where available | Anything, including shipping tools |
| `TestCommonsUI` | SwiftUI with AppKit or UIKit | Test targets that render views |
| `TestCommonsXCUI` | XCTest | UI test targets only |

## Requirements

The package needs a Swift 6.2 toolchain or later and builds in Swift 6 language mode. Your own targets
may use another language mode. CI builds it with Xcode 26.6, and with Swift 6.2 on Linux.

| Platform | Minimum | `TestCommons` | `TestCommonsUI` | `TestCommonsXCUI` |
|---|---|---|---|---|
| iOS, iPadOS | 18 | ✓ | Offscreen and hosted | ✓ |
| Mac Catalyst | 18 | ✓ | Offscreen and hosted | ✓, except device orientation, backgrounding, and system prompt presets |
| macOS | 15 | ✓ | Offscreen and hosted | ✓, except the software keyboard, device orientation, Dynamic Type, and other helpers for iOS features |
| visionOS | 2 | ✓ | Offscreen and hosted | ✓, except device orientation, picker wheels, the scroll wheel, and system prompt presets |
| tvOS | 18 | ✓ | Offscreen and hosted | Waits, assertions, launch configuration, and focus movement; no touch gestures |
| watchOS | 11 | ✓ | Offscreen only | Builds, but no test here runs it; no text entry |
| Linux | | ✓ | | |

Hosted rendering on iOS, Mac Catalyst, tvOS, and visionOS needs a test target with a host app. Each
symbol's documentation names the platforms it is missing on.

## Installation

Add the package, then depend on the products each target needs:

```swift
dependencies: [
    .package(url: "https://github.com/maniramezan/SwiftTestCommons", .upToNextMinor(from: "0.9.0")),
],
targets: [
    .testTarget(
        name: "AppTests",
        dependencies: [.product(name: "TestCommons", package: "SwiftTestCommons")]
    ),
]
```

Use the latest [release](https://github.com/maniramezan/SwiftTestCommons/releases). Before 1.0, a minor
release can contain breaking changes, so pin with `.upToNextMinor(from:)` rather than `from:`.

## TestCommons

Script dependencies, stub HTTP traffic, control time, and wait for asynchronous state:

```swift
import Foundation
import Testing
import TestCommons

@Test func answersFromTheScript() async throws {
    let url = try #require(URL(string: "https://api.example.test/items"))
    try await withStubbedURLSession(outcomes: [.failure(URLError(.timedOut)), .json("[]")]) { stub in
        await #expect(throws: URLError.self) { try await stub.session.data(from: url) }
        let (body, _) = try await stub.session.data(from: url)
        #expect(body == Data("[]".utf8))
        #expect(stub.requestCount == 2)
        #expect(stub.unexpectedRequests.isEmpty)
    }
}

@Test func savesAfterADelay() async throws {
    let clock = ManualClock()
    let saves = CallRecorder<String>()
    let work = Task {
        try await clock.sleep(for: .seconds(30))
        saves.record("draft")
    }
    try await clock.waitForSleepers(1)
    clock.advance(by: .seconds(30))
    #expect(try await saves.waitForCalls(1) == ["draft"])
    try await work.value
}
```

| Task | Main API | Guide |
|---|---|---|
| Record calls and share state with callbacks | `CallRecorder`, `TestValueBox` | [Recording dependency calls](Sources/TestCommons/TestCommons.docc/RecordingDependencyCalls.md) |
| Script results, HTTP responses, and time | `ScriptedResponder`, `StubbedURLSession`, `ManualClock`, `ImmediateClock` | [Faking dependencies and time](Sources/TestCommons/TestCommons.docc/FakingDependenciesAndTime.md) |
| Wait for state and streams, or check that nothing happens | `waitUntil`, `expectStable`, `observeStream`, `AsyncGate` | [Observing asynchronous state](Sources/TestCommons/TestCommons.docc/ObservingAsynchronousState.md) |
| Use scratch files and preferences | `withTemporaryDirectory`, `withTemporaryUserDefaults` | [Isolating temporary storage](Sources/TestCommons/TestCommons.docc/IsolatingTemporaryStorage.md) |
| Read fixtures and script values | `FixtureDirectory`, `ScriptedValues`, `jsonRoundTrip` | [Loading fixtures](Sources/TestCommons/TestCommons.docc/LoadingFixtures.md) |
| Check order, rows, overlap, and gaps | `ReadingOrder`, `FrameGeometry` | [Checking reading order](Sources/TestCommons/TestCommons.docc/CheckingReadingOrder.md) |
| Locate stored snapshots | `SnapshotReferenceDirectory` | [Finding snapshot references](Sources/TestCommons/TestCommons.docc/FindingSnapshotReferences.md) |

## TestCommonsUI

Render SwiftUI views offscreen, or in a real window when platform controls and lazy containers must
behave as they do in an app. Operations that can fail throw a `RenderingError`:

```swift
import SwiftUI
import Testing
import TestCommonsUI

@MainActor
@Test func bannerLooksDifferentInDarkMode() throws {
    let banner = Text("Offline").padding().background(.background)
    let size = CGSize(width: 200, height: 40)
    let light = try withHostedView(
        banner, size: size, scale: 2, appearance: RenderAppearance(colorScheme: .light)
    ) { hosted in
        try hosted.waitForStableRender()
    }
    let dark = try withHostedView(
        banner, size: size, scale: 2, appearance: RenderAppearance(colorScheme: .dark)
    ) { hosted in
        try hosted.waitForStableRender()
    }
    #expect(light != dark)
}
```

| Task | Main API | Guide |
|---|---|---|
| Render offscreen or in a window | `ViewRendering`, `withHostedView`, `HostedView` | [Rendering SwiftUI views](Sources/TestCommonsUI/TestCommonsUI.docc/RenderingSwiftUIViews.md) |
| Force dark mode, direction, or text size | `RenderAppearance` | [Forcing an appearance](Sources/TestCommonsUI/TestCommonsUI.docc/ForcingAnAppearance.md) |
| Compare with a tolerance and show differences | `RenderedFrame`, `RenderComparison` | [Comparing renders](Sources/TestCommonsUI/TestCommonsUI.docc/ComparingRenders.md) |
| Read where views were placed | `reportingTestFrame(_:)`, `reportedFrames()` | [Checking view frames](Sources/TestCommonsUI/TestCommonsUI.docc/CheckingViewFrames.md) |
| Capture a view the test owns | `ViewRendering.waitForStableRender` | [Observing caller-owned views](Sources/TestCommonsUI/TestCommonsUI.docc/ObservingCallerOwnedViews.md) |
| Tell a failed render from a wrong picture | `RenderingError` | [Handling rendering errors](Sources/TestCommonsUI/TestCommonsUI.docc/HandlingRenderingErrors.md) |

## TestCommonsXCUI

Waits and interactions are methods on XCTest's own types. Every timeout is a `Duration` you choose, and
failures are reported at the caller:

```swift
import TestCommonsXCUI
import XCTest

final class CheckoutUITests: XCTestCase {
    @MainActor
    func testPayingWithSavedAddress() {
        let app = XCUIApplication()
        app.configureLocale(language: "ar", locale: "ar_EG")
        app.configureLayoutDirection(.rightToLeft)
        app.launch()

        app.textFields["email"].replaceText(with: "user@example.com", timeout: .seconds(10), named: "Email")
        app.dismissKeyboard(by: .returnKey(), timeout: .seconds(5))
        app.buttons.matching(identifier: "address").waitForSelectedCount(1, timeout: .seconds(5))

        let pay = app.buttons["pay"]
        app.scrollViews["checkout"].scrollToHittable(pay, revealing: .below, maxAttempts: 10, named: "Pay")
        pay.tap()
        app.staticTexts["status"].waitForLabel("Paid", timeout: .seconds(10), answering: [.savePassword])
    }
}
```

| Task | Main API | Guide |
|---|---|---|
| Wait for state, labels, counts, and selected counts | `wait(for:)`, `waitToBeHittable`, `waitForCount`, `waitForSelectedCount` | [Waiting for element state](Sources/TestCommonsXCUI/TestCommonsXCUI.docc/WaitingForElementState.md) |
| Answer system sheets and permission alerts | `SystemPrompt`, `answering:` | [Answering system prompts](Sources/TestCommonsXCUI/TestCommonsXCUI.docc/AnsweringSystemPrompts.md) |
| Scroll until an element is reachable | `scrollToHittable`, `scrollToEdge`, `pullToRefresh` | [Scrolling to elements](Sources/TestCommonsXCUI/TestCommonsXCUI.docc/ScrollingToElements.md) |
| Type text, and show or dismiss the keyboard | `replaceText`, `replaceSecureText`, `waitForKeyboard`, `dismissKeyboard` | [Entering text](Sources/TestCommonsXCUI/TestCommonsXCUI.docc/EnteringText.md) |
| Assert layout and audit accessibility | `XCTAssertReadingOrder`, `XCTAssertNoOverlap`, `XCTAssertAccessibilityAudit` | [Checking layout](Sources/TestCommonsXCUI/TestCommonsXCUI.docc/CheckingLayout.md) |
| Set locale, text size, and environment | `configureLocale`, `configureContentSizeCategory`, `attachDiagnosticsIfFailed` | [Configuring UI test launches](Sources/TestCommonsXCUI/TestCommonsXCUI.docc/ConfiguringUITestLaunches.md) |
| Relaunch, rotate, and set controls | `relaunch`, `withOrientation`, `setSwitch`, `adjustSlider` | [Driving the app and device](Sources/TestCommonsXCUI/TestCommonsXCUI.docc/DrivingTheAppAndDevice.md) |

## Related packages

[SwiftMacroTestCommons](https://github.com/maniramezan/SwiftMacroTestCommons) is the companion
package for macro tests. Its Swift Testing macro-expansion adapter supports diagnostics and fix-its
and preserves failure locations. It is separate because SwiftPM applies platform minimums
package-wide: it supports macOS 13 and iOS 17, and core consumers never resolve SwiftSyntax.

`Integrations/ConsumerTests` verifies generated UserDefaultMacro code against isolated
preferences at TestCommons' deployment minimums without raising UserDefaultMacro's
platform requirements. It uses the sibling UserDefaultMacro checkout by default;
`USERDEFAULT_MACRO_PATH` overrides it. Local paths are used only by this harness.

```sh
swift test --package-path Integrations/ConsumerTests
```

`Integrations/UITestHost` is a small iOS app that exercises `TestCommonsXCUI` against real SwiftUI
screens: delayed state, lazy lists, a split layout, a carousel, text fields, showing and dismissing the
software keyboard, match and selected counts, controls, system prompts, and forced right-to-left layout.
Its `UITestHostUnitTests` target runs the `TestCommonsUI` hosted rendering tests, which need a host app.
CI runs both on two simulators. The project is generated from `project.yml` with
[XcodeGen](https://github.com/yonaskolb/XcodeGen) and checked in, so running it needs only Xcode:

```sh
xcodebuild test -project Integrations/UITestHost/UITestHost.xcodeproj -scheme UITestHost \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -parallel-testing-enabled YES -parallel-testing-worker-count 2 \
  -parallelize-tests-among-destinations
```

The last option shares the test classes among the simulators. Leave it out to run every test on each one.

A newly created simulator ignores the appearance tests' changes until its appearance has changed
once. With the simulator booted, run `xcrun simctl ui <device> appearance dark`, then the same
command with `light`.

## Documentation

The Swift Package Index hosts the API reference and guides for
[TestCommons](https://swiftpackageindex.com/maniramezan/SwiftTestCommons/documentation/testcommons),
[TestCommonsUI](https://swiftpackageindex.com/maniramezan/SwiftTestCommons/documentation/testcommonsui), and
[TestCommonsXCUI](https://swiftpackageindex.com/maniramezan/SwiftTestCommons/documentation/testcommonsxcui).
`.spi.yml` configures them; the sources live in `Sources/<Product>/<Product>.docc`.

With Xcode and its iOS Simulator SDK installed, build and check all archives:

```sh
python3 Scripts/build-documentation.py
```

The check builds for iOS, with DocC warnings as errors, and for macOS, where links may fail only for API
that differs between the platforms. Every declared public API needs documentation, parameter and return
descriptions, and a place under a heading in a Topics section. Every Swift example in this file and the
guides must type-check, except package manifest excerpts. CI runs the same check.

Open a generated archive in Xcode:

```sh
open .build/documentation/Build/Products/Debug-iphonesimulator/TestCommons.doccarchive
```

## Contributing

Work on a feature branch and merge through a pull request; run
`git config --local core.hooksPath .githooks` once per checkout to block direct pushes to `main`.
Run these before opening a pull request (CI runs the same checks):

```sh
swift build
swift test --enable-code-coverage
python3 Scripts/check-coverage.py --diff-base origin/main
swift format lint --strict --recursive Package.swift Sources Tests Integrations
python3 Scripts/build-documentation.py
```

- Each product keeps a line-coverage floor (`TARGET_THRESHOLDS` in the script). Floors only go up.
- At least 90% of executable lines changed since the merge base must be covered. In GitHub
  Actions, each uncovered changed line is annotated on the pull request.
- `TestCommonsXCUI` is exempt from the changed-line check because its `XCUIElement` waits need a
  UI-test host; `Integrations/UITestHost` covers them on a simulator instead. Keep its floor
  rising by moving pure logic into internal functions with unit tests.

Conventional Commits drive automated tagging and GitHub Releases (see `.github/workflows/release.yml`).
There is no `CHANGELOG.md`; release notes live on the GitHub Release. See [AGENTS.md](AGENTS.md)
for code conventions.

## License

MIT.
