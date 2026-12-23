#if XCUI_GESTURES
    import Foundation
    import SwiftTestCommons

    /// A drag gesture, relative to its container's origin, that scrolls one viewport step.
    struct ScrollDrag {
        enum Axis {
            case vertical
            case horizontal
        }

        static let pressDuration: TimeInterval = 0.05
        // Holding at the end stops momentum, so drags can move fast without flinging.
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
        /// any keyboard.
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
            guard
                let viewport = ScrollRegion.visible(
                    container: container, window: window, keyboard: keyboard, bars: bars, axis: axis)
            else { return nil }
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
    }
#endif
