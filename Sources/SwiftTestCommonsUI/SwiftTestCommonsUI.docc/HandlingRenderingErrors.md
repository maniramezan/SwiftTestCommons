# Handling rendering errors

Tell a failed render apart from a wrong picture.

## Overview

Operations that can fail throw ``RenderingError``. Mark the test `throws` and let the error reach the
test framework: its description names the cause. Nothing returns `nil`, `false`, or blank pixels for a
failure, so a negative check such as `!matches` cannot pass because rendering broke.

| Error | Usual cause |
|---|---|
| ``RenderingError/notDrawn`` | A UIKit test bundle has no host application. Render offscreen or add a host. |
| ``RenderingError/closed`` | The ``HostedView`` was used after ``HostedView/close()`` or outside the `withHostedView` closure. |
| ``RenderingError/invalidSize(_:)`` | The content or view has no height or width. |
| ``RenderingError/unstable`` | The view animates, or content was still arriving at the deadline. |
| ``RenderingError/sizeMismatch(first:second:)`` | The images were rendered at different sizes or scales. |
| ``RenderingError/decodingFailed`` | The reference file is not an image. |
| ``RenderingError/captureFailed``, ``RenderingError/encodingFailed`` | The system could not create the bitmap or image. |

An asynchronous wait whose task is cancelled throws `CancellationError`, not a ``RenderingError``.

### Expect a specific error

The error is equatable, so a test can require one case:

```swift
import SwiftUI
import Testing
import SwiftTestCommonsUI

@MainActor
@Test func emptyContentHasNoHeight() {
    #expect(throws: RenderingError.invalidSize(CGSize(width: 100, height: 0))) {
        try ViewRendering.renderedFrame(rendering: Color.clear.frame(height: 0), fittingWidth: 100)
    }
}
```

### Keep programming mistakes separate

Arguments that can never be valid, such as a negative scale or a tolerance fraction above 1, are
programming mistakes. They stop the test process instead of throwing. Each API lists them as
preconditions.
