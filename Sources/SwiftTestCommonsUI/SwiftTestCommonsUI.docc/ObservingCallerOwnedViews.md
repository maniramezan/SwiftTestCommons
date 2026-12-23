# Observing caller-owned views

Render and wait for a platform view that your test, not this library, puts in a window.

## Overview

Use ``ViewRendering`` when the hierarchy already exists: an `NSView` or `UIView` under test, or a
screen that a view controller presented. ``RenderableView`` names the platform's view type, so one
helper compiles for AppKit and UIKit.

```swift
import SwiftUI
import SwiftTestCommonsUI

@MainActor
func settledPNG(of view: RenderableView) async throws -> Data {
    try await ViewRendering.waitForStableRender(view, scale: 2, timeout: .seconds(2)).pngData()
}
```

Attach the view to a window first and keep both alive until the wait ends; the library does not
retain or close them. The view's bounds decide the output size. An empty view throws
``RenderingError/invalidSize(_:)``. On UIKit platforms the test target needs a host application, or
captures throw ``RenderingError/notDrawn``. watchOS has no platform views to capture.

``ViewRendering/renderedFrame(of:scale:)`` captures once, without waiting. It performs layout but
does not run the run loop, so state changes that are still queued are not in the result.

### Reach the platform view of a hosted SwiftUI view

``HostedView/view`` is the ``RenderableView`` that draws the content, and ``HostedView/window`` is
its window. Use them for platform assertions, such as the first responder. The wait and capture
methods on ``HostedView`` already cover its own view.
