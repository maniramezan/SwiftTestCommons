#if XCUI_GESTURES
    import Foundation
    import SwiftTestCommons
    import XCTest

    /// A drag gesture, relative to its container's origin, that scrolls one viewport step.
    struct ScrollDrag {
        enum Axis {
            case vertical
            case horizontal
        }

        static let pressDuration: TimeInterval = 0.05
        // In points per second. A scroll view keeps coasting after a faster release, however long the
        // finger holds still first: iOS 27 simulators can coast from about 275, and at `.fast` can pass
        // several short viewports. A slower drag also takes no longer, as nothing has to settle.
        static let velocity: XCUIGestureVelocity = 200
        static let holdDuration: TimeInterval = 0.1
        // Holding lets a refresh control settle past its threshold before the release.
        static let refreshHoldDuration: TimeInterval = 0.3
        // Each step covers 65% of the viewport: long enough to cut gestures, and short
        // enough that any target under a third of the viewport is fully shown at some step.
        static let startFraction: CGFloat = 0.8
        static let endFraction: CGFloat = 0.15
        static let stepFraction = startFraction - endFraction

        let start: CGPoint
        let end: CGPoint

        /// Plans a drag within `region`, the visible part of `container`.
        ///
        /// Vertical drags reveal content below unless the target lies above the region.
        /// Horizontal drags reveal content after the region in `direction` unless the
        /// target lies on the other side. `reversed` flips the default drag, for when content
        /// stopped moving because the scroll reached its end; a target beyond the region
        /// always decides the direction.
        init(
            axis: Axis = .vertical, container: CGRect, region: CGRect, target: CGRect?,
            direction: ReadingDirection = .leftToRight, reversed: Bool = false
        ) {
            let target = target.flatMap { $0.isEmpty ? nil : $0 }
            switch axis {
            case .vertical:
                let x = region.midX - container.minX
                let upperY = region.minY - container.minY + region.height * Self.endFraction
                let lowerY = region.minY - container.minY + region.height * Self.startFraction
                let revealAbove: Bool
                if let target, target.midY < region.minY {
                    revealAbove = true
                } else if let target, target.midY > region.maxY {
                    revealAbove = false
                } else {
                    revealAbove = reversed
                }
                start = CGPoint(x: x, y: revealAbove ? upperY : lowerY)
                end = CGPoint(x: x, y: revealAbove ? lowerY : upperY)
            case .horizontal:
                let y = region.midY - container.minY
                let leftX = region.minX - container.minX + region.width * Self.endFraction
                let rightX = region.minX - container.minX + region.width * Self.startFraction
                let revealLeft: Bool
                if let target, target.midX < region.minX {
                    revealLeft = true
                } else if let target, target.midX > region.maxX {
                    revealLeft = false
                } else {
                    revealLeft = (direction == .rightToLeft) != reversed
                }
                start = CGPoint(x: revealLeft ? leftX : rightX, y: y)
                end = CGPoint(x: revealLeft ? rightX : leftX, y: y)
            }
        }
    }
#endif
