# ``SwiftTestCommonsUI``

SwiftUI hosting, rendering, and image comparison for tests on Apple platforms.

## Overview

Render SwiftUI content offscreen in any test bundle, or host it in a real window when
platform-backed controls must behave as they do in an app. Both renderers take the same
``RenderAppearance`` and produce the same ``RenderedFrame``, so results compare directly.
Operations that can fail throw a ``RenderingError`` that names the cause.

```swift
import SwiftUI
import SwiftTestCommonsUI

@MainActor
func renderFixture() throws -> RenderedFrame {
    try ViewRendering.renderedFrame(rendering: Text("Ready"), size: CGSize(width: 200, height: 100))
}
```

The product requires a Swift 6.2 toolchain, works in Swift 6 language mode, and supports iOS and
Mac Catalyst 18, macOS 15, tvOS 18, visionOS 2, and watchOS 11 or later. What a platform can do
depends on its window framework:

| Platform | Offscreen rendering | Hosting in a window |
|---|---|---|
| macOS | Any test bundle | Any test bundle, with AppKit |
| iOS, Mac Catalyst, tvOS, visionOS | Any test bundle | Test bundles with a host application, with UIKit |
| watchOS | Any test bundle | Not available; ``HostedView`` and its helpers do not exist there |

The product does not import a testing framework, so it works with Swift Testing and XCTest. Use the
separate `SwiftTestCommons` product for reading-order checks, dependency spies, and fixtures, and
`SwiftTestCommonsXCUI` for XCUITest interactions with a running application.

## Topics

### Guides

- <doc:RenderingSwiftUIViews>
- <doc:ForcingAnAppearance>
- <doc:ComparingRenders>
- <doc:CheckingViewFrames>
- <doc:ObservingCallerOwnedViews>
- <doc:HandlingRenderingErrors>

### Hosting in a window

- ``HostedView``
- ``withHostedView(_:size:visible:scale:appearance:_:)-2l8ej``
- ``withHostedView(_:size:visible:scale:appearance:_:)-6fdxl``
- ``withHostedView(_:fittingWidth:visible:scale:appearance:_:)-2wf64``
- ``withHostedView(_:fittingWidth:visible:scale:appearance:_:)-8mwas``

### Rendering offscreen and caller-owned views

- ``ViewRendering``
- ``RenderableView``

### Controlling the appearance

- ``RenderAppearance``

### Comparing renders

- ``RenderedFrame``
- ``RenderComparison``

### Reporting view frames

- ``SwiftUICore/View/reportingTestFrame(_:)``

### Handling failures

- ``RenderingError``
