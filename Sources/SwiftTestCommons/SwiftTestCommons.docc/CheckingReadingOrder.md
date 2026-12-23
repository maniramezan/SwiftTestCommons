# Checking reading order

Check frame order, rows, containment, overlap, and gaps without depending on a view or testing framework.

## Overview

### Use a common coordinate space

``ReadingOrder`` compares frame centers in screen coordinates, where increasing
horizontal coordinates point right. Convert frames into the same coordinate space
before comparing them. Screen-coordinate vertical centers identify rows; the helpers
do not implement reading order across multiple rows.

```swift
import CoreGraphics
import SwiftTestCommons

let leading = CGRect(x: 80, y: 20, width: 30, height: 30)
let trailing = CGRect(x: 40, y: 20, width: 30, height: 30)
let follows = ReadingOrder.follows(trailing, leading, in: .rightToLeft)
assert(follows)
```

Equal horizontal centers do not advance in either direction. Overlap is allowed;
use an additional edge or intersection check if separation matters to your test.

### Choose a row tolerance

``ReadingOrder/defaultRowTolerance`` is one point. Every tolerance is inclusive: a
difference equal to the tolerance matches, and a tolerance of zero demands equal
centers. Pass the same tolerance to row selection and order validation when rendering
produces fractional offsets.

Empty, null, infinite, or nonfinite frames never share a row. Neither do frames
compared with negative, infinite, or NaN tolerances. This prevents unavailable
geometry from being interpreted as a successful layout check.

### Check a whole row

``ReadingOrder/firstViolation(in:direction:rowTolerance:)`` takes frames in their logical
order and returns the index of the first one that leaves the row or does not advance, or
`nil` when the row is in order. Use the index to name the offending element.

```swift
import CoreGraphics
import SwiftTestCommons

let toolbarItems = [0, 50, 100].map { CGRect(x: $0, y: 0, width: 44, height: 44) }
let violation = ReadingOrder.firstViolation(in: toolbarItems, direction: .leftToRight)
assert(violation == nil)
// Mirroring the layout reverses the order, so the second item is the first violation.
assert(ReadingOrder.firstViolation(in: toolbarItems, direction: .rightToLeft) == 1)
```

Use ``FrameGeometry/sharesRow(_:_:tolerance:)`` when only the row matters.

### Select a pair in a grid

``ReadingOrder/firstAdjacentPair(in:successor:rowTolerance:)`` searches logical keys
in ascending order. Missing successors and row breaks are skipped; the next dictionary
key is not substituted for a missing logical successor.

```swift
import CoreGraphics
import SwiftTestCommons

let frames: [Int: CGRect] = [
    1: CGRect(x: 80, y: 0, width: 30, height: 30),
    2: CGRect(x: 0, y: 40, width: 30, height: 30),
    3: CGRect(x: 40, y: 40, width: 30, height: 30),
]
let pair = ReadingOrder.firstAdjacentPair(in: frames) { key in
    // The terminal key does not advance, so it is safely skipped.
    key < 3 ? key + 1 : key
}
if let pair {
    assert(ReadingOrder.follows(pair.second, pair.first, in: .leftToRight))
}
```

The successor closure is called for each examined key, including a terminal key if
the search reaches it. Avoid arithmetic overflow and handle every input safely.
Selection only checks rows; validate the returned pair's direction separately.

### Check containment, overlap, gaps, and alignment

``FrameGeometry`` answers the other questions a layout test asks of two frames. Like the
reading-order checks, it needs one coordinate space and never matches an unusable frame.

```swift
import CoreGraphics
import SwiftTestCommons

let card = CGRect(x: 0, y: 0, width: 200, height: 100)
let icon = CGRect(x: 16, y: 30, width: 40, height: 40)
let title = CGRect(x: 64, y: 35, width: 120, height: 30)

assert(FrameGeometry.contains(title, in: card))
assert(!FrameGeometry.overlaps(icon, title))
assert(FrameGeometry.horizontalGap(between: icon, and: title) == 8)
assert(FrameGeometry.sharesRow(icon, title))
assert(!FrameGeometry.sharesColumn(icon, title))
```

``FrameGeometry/contains(_:in:tolerance:)`` accepts an outward margin for rounding. Frames
that only touch do not overlap, and their gap is zero.
``FrameGeometry/sharesRow(_:_:tolerance:)`` compares vertical centers and
``FrameGeometry/sharesColumn(_:_:tolerance:)`` compares horizontal centers. The gap
functions return `nil` for an unusable frame; check ``FrameGeometry/isUsable(_:)`` first to
report a missing measurement separately from a wrong one.

### Report a UI test failure

In an XCTest UI target, import `SwiftTestCommonsXCUI` and use `XCTAssertReadingOrder`.
Pass the frames, direction, optional context label, and `rowTolerance:`. Its failure
message includes both frames and points at the calling test by default.
