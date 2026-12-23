# Forcing an appearance

Render the same view in dark mode, right to left, or at another text size on every platform.

## Overview

``RenderAppearance`` holds the overrides. The offscreen renderers and ``HostedView`` accept the same
value. Settings you leave out keep the system value.

```swift
import SwiftUI
import SwiftTestCommonsUI

@MainActor
func renderVariants() throws -> [RenderedFrame] {
    let variants = [
        RenderAppearance(colorScheme: .light),
        RenderAppearance(colorScheme: .dark, colorSchemeContrast: .increased),
        RenderAppearance(layoutDirection: .rightToLeft, locale: Locale(identifier: "ar")),
        RenderAppearance(dynamicTypeSize: .accessibility1, legibilityWeight: .bold),
    ]
    return try variants.map { appearance in
        try ViewRendering.renderedFrame(
            rendering: Label("Inbox", systemImage: "tray"), fittingWidth: 200, scale: 2, appearance: appearance)
    }
}
```

### Know what an override reaches

Each override is set in the SwiftUI environment at the root of the content, both hosted and
offscreen. A modifier inside the content, such as `.environment(\.layoutDirection, .leftToRight)`,
still wins for its own subtree. Setting ``RenderAppearance/locale`` does not change
``RenderAppearance/layoutDirection``; set both for a right-to-left language.

A hosted view also passes overrides to controls backed by the platform:

| Override | AppKit | UIKit |
|---|---|---|
| ``RenderAppearance/colorScheme`` | View appearance | Trait |
| ``RenderAppearance/layoutDirection`` | View layout direction | Trait |
| ``RenderAppearance/colorSchemeContrast`` | Environment only | Trait |
| ``RenderAppearance/dynamicTypeSize`` | Environment only | Trait |
| ``RenderAppearance/legibilityWeight`` | Environment only | Trait |
| ``RenderAppearance/horizontalSizeClass``, ``RenderAppearance/verticalSizeClass`` | Environment only | Trait |
| ``RenderAppearance/locale`` | Environment only | Environment only |

macOS text styles have one size, so a Dynamic Type override there affects views that read the
environment value but does not resize system text styles.

### Keep the rest of the setup equal

Compare renders only when they share a scale, size, and appearance. Pass a fixed `scale` when a
reference is shared between machines; for hosted views, `nil` uses the display's scale. Fonts,
antialiasing, and OS versions can still change pixels.
