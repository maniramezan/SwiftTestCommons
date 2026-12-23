#if XCUI_GESTURES
    import Foundation
    import TestCommons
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
        private static let startFraction: CGFloat = 0.8
        private static let endFraction: CGFloat = 0.15
        static let stepFraction = startFraction - endFraction

        let start: CGPoint
        let end: CGPoint

        /// Plans a drag within the visible part of `container`, below any bar over its top and above
        /// any keyboard and what is attached to it.
        ///
        /// Content scrolls under a navigation bar, so a container's frame can include one. A drag
        /// that starts on the bar does not scroll the content, and in a sheet it moves the sheet.
        ///
        /// Vertical drags reveal content below unless the target lies above the viewport.
        /// Horizontal drags reveal content after the viewport in `direction` unless the
        /// target lies on the other side. `reversed` flips the default drag, for when content
        /// stopped moving because the scroll reached its end; a target beyond the viewport
        /// always decides the direction.
        init?(
            axis: Axis = .vertical, container: CGRect, window: CGRect, keyboard: CGRect?, bars: [CGRect] = [],
            target: CGRect?, direction: ReadingDirection = .leftToRight, reversed: Bool = false
        ) {
            var viewport = container.intersection(window)
            let top = Self.contentTop(of: viewport, below: bars)
            // A hidden keyboard can keep an empty frame inside the window, which covers nothing.
            if let keyboard, keyboardVisibility(of: [keyboard], appFrame: viewport) == .shown {
                viewport.size.height = max(0, keyboard.standardized.minY - viewport.minY)
            }
            viewport.size.height = max(0, viewport.maxY - top)
            viewport.origin.y = top
            guard !viewport.isNull && !viewport.isEmpty else { return nil }
            let target = target.flatMap { $0.isEmpty ? nil : $0 }
            switch axis {
            case .vertical:
                let x = viewport.midX - container.minX
                let upperY = viewport.minY - container.minY + viewport.height * Self.endFraction
                let lowerY = viewport.minY - container.minY + viewport.height * Self.startFraction
                let revealAbove: Bool
                if let target, target.midY < viewport.minY {
                    revealAbove = true
                } else if let target, target.midY > viewport.maxY {
                    revealAbove = false
                } else {
                    revealAbove = reversed
                }
                start = CGPoint(x: x, y: revealAbove ? upperY : lowerY)
                end = CGPoint(x: x, y: revealAbove ? lowerY : upperY)
            case .horizontal:
                let y = viewport.midY - container.minY
                let leftX = viewport.minX - container.minX + viewport.width * Self.endFraction
                let rightX = viewport.minX - container.minX + viewport.width * Self.startFraction
                let revealLeft: Bool
                if let target, target.midX < viewport.minX {
                    revealLeft = true
                } else if let target, target.midX > viewport.maxX {
                    revealLeft = false
                } else {
                    revealLeft = (direction == .rightToLeft) != reversed
                }
                start = CGPoint(x: revealLeft ? leftX : rightX, y: y)
                end = CGPoint(x: revealLeft ? rightX : leftX, y: y)
            }
        }

        /// Where the content of `viewport` begins below the bars that lie over its upper half.
        ///
        /// A bar that covers the whole viewport holds the container instead of overlapping it, so it
        /// is ignored, as is a bar in another pane.
        private static func contentTop(of viewport: CGRect, below bars: [CGRect]) -> CGFloat {
            bars.filter { bar in
                FrameGeometry.isUsable(bar) && FrameGeometry.overlaps(bar, viewport)
                    && bar.midY < viewport.midY && bar.maxY < viewport.maxY
            }
            .map(\.maxY).reduce(viewport.minY, max)
        }
    }
#endif
