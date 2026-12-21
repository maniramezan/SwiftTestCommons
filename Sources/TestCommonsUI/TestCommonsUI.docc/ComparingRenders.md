# Comparing renders

Decide whether two renders are the same picture, and show where they differ.

## Overview

### Compare exactly

``RenderedFrame`` is equatable: two frames are equal when their size and every pixel match. That is
the right check between two renders from one test, such as proving that a view draws something:

```swift
import SwiftUI
import Testing
import TestCommonsUI

@MainActor
@Test func bannerDrawsContent() throws {
    let size = CGSize(width: 200, height: 40)
    let blank = try withHostedView(Color.clear, size: size, scale: 1) { try $0.render() }
    let isDrawn = try withHostedView(Text("Offline"), size: size, scale: 1) { hosted in
        try hosted.waitForStableRender()
        return try hosted.rendersDifferently(from: blank)
    }
    #expect(isDrawn)
}
```

### Allow small differences

A stored reference image often comes from another machine, where antialiasing can differ slightly.
``RenderComparison`` counts the pixels that differ, with two tolerances:

- `channelTolerance` is the largest difference in any color channel, from 0 to 255, that still counts
  as the same pixel. Values of 1 to 3 absorb rounding.
- `maximumDifferingFraction` is the share of pixels that may exceed that tolerance. Keep it small: in
  a large image, 0.01 can hide a missing icon.

```swift
import Foundation
import TestCommonsUI

func matchesReference(_ frame: RenderedFrame, pngReference: Data) throws -> Bool {
    try RenderComparison.matches(
        frame, RenderedFrame(imageData: pngReference), channelTolerance: 2, maximumDifferingFraction: 0.001)
}
```

``HostedView/matches(_:channelTolerance:maximumDifferingFraction:)`` applies the same check to a
hosted view. ``RenderComparison`` also accepts two encoded images as `Data`. Use
`differingPixelFraction` to report how far apart two images are.

Images of different pixel sizes are never compared. The comparison throws
``RenderingError/sizeMismatch(first:second:)``, which usually means the scale or size differs.

### Show the difference

`differenceImage` marks differing pixels in red over a faded copy of the first image. Encode it with
``RenderedFrame/pngData()`` and attach it when the comparison fails:

```swift
import SwiftUI
import TestCommonsUI

@MainActor
func differenceFromReference(_ hosted: HostedView<Text>, reference: RenderedFrame) throws -> Data? {
    let frame = try hosted.render()
    guard try !RenderComparison.matches(frame, reference, channelTolerance: 2) else {
        return nil
    }
    return try RenderComparison.differenceImage(between: frame, and: reference, channelTolerance: 2).pngData()
}
```
