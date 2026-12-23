# Rendering SwiftUI views

Choose an offscreen or hosted renderer, and wait until the content has settled.

## Overview

### Render offscreen without a window

``ViewRendering/renderedFrame(rendering:size:scale:appearance:)`` uses SwiftUI's `ImageRenderer`.
It needs no window or host application, so it works in package test bundles on every platform.

```swift
import SwiftUI
import Testing
import SwiftTestCommonsUI

@MainActor
@Test func badgeRendersContent() throws {
    let size = CGSize(width: 80, height: 24)
    let blank = try ViewRendering.renderedFrame(rendering: Color.clear, size: size)
    let badge = try ViewRendering.renderedFrame(rendering: Text("New"), size: size)
    #expect(badge != blank)
}
```

The output has `size` times `scale` pixels. The default scale of 1 keeps the pixel size independent
of the test device. To size the image from the content instead, pass a width to
``ViewRendering/renderedFrame(rendering:fittingWidth:scale:appearance:)``.

Views backed by platform controls, such as lists, scroll views, and text fields, render as
placeholders offscreen. Host those in a window.

### Host a view in a window

``HostedView`` places the view in a real `NSWindow` or `UIWindow`, so platform-backed controls,
lazy containers, and layout passes behave as they do in an app. `withHostedView` closes the window
when its closure returns or throws:

```swift
import SwiftUI
import SwiftTestCommonsUI

@MainActor
func renderList() throws -> RenderedFrame {
    let list = List(0..<3, id: \.self) { Text("Row \($0)") }
    return try withHostedView(list, size: CGSize(width: 200, height: 200), scale: 2) { hosted in
        try hosted.waitForStableRender()
    }
}
```

Create a ``HostedView`` directly when the host must outlive one closure, and call
``HostedView/close()`` when finished, normally in `defer`. A host released without being closed
closes itself.

On iOS, Mac Catalyst, tvOS, and visionOS, SwiftUI builds a hosted hierarchy only in a test target
that has a host application. In a hostless package test bundle, renders throw
``RenderingError/notDrawn`` rather than return blank pixels, so a comparison cannot pass by
accident. Use the offscreen renderer there.

### Size and show the window

``HostedView/init(_:fittingWidth:visible:scale:appearance:)`` sizes the window to the content's ideal
height at a fixed width. Content fills the window without safe-area insets, so a display cutout does
not move it.

Windows are shown by default because lazy containers can wait for visibility before they build their
children. Pass `false` for `visible` when the content does not need it and a window should not appear
on the screen during a macOS test run.

### Wait for stable frames

`waitForStableRender` samples the view until consecutive frames match, and returns the settled
frame. By default three identical frames in a row are enough. Animated views may never settle; the
wait then throws ``RenderingError/unstable``.

In an `async` test the wait suspends between samples, so tasks and main-queue work can deliver
content:

```swift
import SwiftUI
import SwiftTestCommonsUI

struct Greeting: View {
    @State private var name = ""

    var body: some View {
        Text("Hello \(name)").task { name = "Taylor" }
    }
}

@MainActor
func renderGreeting() async throws -> RenderedFrame {
    try await withHostedView(Greeting(), size: CGSize(width: 200, height: 40)) { hosted in
        try await hosted.waitForStableRender()
    }
}
```

In a synchronous test the wait pumps the main run loop instead. The test keeps the main actor
meanwhile, so work queued there may not run until the test ends.

Stable pixels do not prove that content arrived: an empty view is stable immediately. Compare with a
blank render, as <doc:ComparingRenders> shows, when that distinction matters.

The default timeout of 5 seconds suits local layout and rendering. Pass your own when content depends
on slower work.

### Serialize rendering tests

Other main-actor tests can run while a wait pumps the run loop or is suspended. Nest every suite that
hosts views in one suite with the `.serialized` trait, so that rendering tests do not interleave.
