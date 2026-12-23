# Checking view frames

Read where SwiftUI placed individual views, without an accessibility tree or a running app.

## Overview

Mark the views of interest with ``SwiftUICore/View/reportingTestFrame(_:)`` and give each an
identifier. After layout, ``HostedView/reportedFrames()`` returns the frames by identifier.

```swift
import SwiftUI
import Testing
import SwiftTestCommonsUI

@MainActor
@Test func toolbarMirrorsRightToLeft() throws {
    let toolbar = HStack {
        Text("Back").reportingTestFrame("back")
        Spacer()
        Text("Done").reportingTestFrame("done")
    }
    let frames = try withHostedView(
        toolbar, size: CGSize(width: 300, height: 44), appearance: RenderAppearance(layoutDirection: .rightToLeft)
    ) { hosted in
        try hosted.reportedFrames()
    }
    let back = try #require(frames["back"])
    let done = try #require(frames["done"])
    #expect(done.maxX <= back.minX)
}
```

Frames are in points from the top-left corner of the render. The horizontal axis is physical: `x`
grows to the right in right-to-left layouts too. That is the form the `ReadingOrder` checks in the
`SwiftTestCommons` product expect, so the frames can be passed to them directly.

The modifier changes neither layout nor pixels, and does nothing outside a ``HostedView``. It can stay
in a view that production code shares with tests, or be added only in fixtures. Lazy containers report
only the children they have built. Identifiers must be unique in one host.

If frames depend on content that arrives later, wait with `waitForStableRender` before reading them.
