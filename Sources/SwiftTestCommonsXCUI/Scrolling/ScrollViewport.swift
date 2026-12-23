#if XCUI_GESTURES
    import CoreGraphics
    import SwiftTestCommons

    /// The window a scroll is made in and everything over it that a gesture must avoid, in screen
    /// coordinates.
    struct ScrollViewport: Equatable {
        /// The shortest region a drag is made in, along the drag.
        ///
        /// A drag covers part of its region and a scroll view ignores its first 10 points, so a
        /// shorter region leaves drags that hardly move the content.
        static let minRegionLength: CGFloat = 44

        /// The window's frame, or nil when it could not be read.
        var window: CGRect?
        /// The frame of the keyboard on screen.
        var keyboard: CGRect?
        /// Navigation bars, toolbars, and tab bars, wherever they lie.
        var bars: [CGRect] = []

        /// The part of `container` in which a drag along `axis` meets no bar and no keyboard, or nil
        /// when none is large enough.
        ///
        /// Content scrolls under bars, so a container's frame can include them. A drag that starts on
        /// one does not scroll the content, and in a sheet it moves the sheet. Only what the drag
        /// would cross counts, not a bar in another pane. Of the bands that remain, as above and
        /// below a floating keyboard, the tallest is used.
        func visibleRegion(of container: CGRect, along axis: ScrollDrag.Axis) -> CGRect? {
            let visible = window.map { container.intersection($0) } ?? container
            guard FrameGeometry.isUsable(visible) else { return nil }
            // A bar that covers the container's whole height holds it, as around a row of filters.
            let coveringBars = bars.filter { $0.minY > visible.minY || $0.maxY < visible.maxY }
            let obstructions = (coveringBars + [keyboard.map(blockedArea)].compactMap { $0 }).filter {
                crossesDrag($0, in: visible, along: axis)
            }
            let region = Self.tallestBand(of: visible, avoiding: obstructions)
            let length = axis == .vertical ? region.height : region.width
            return region.height > 0 && length >= Self.minRegionLength ? region : nil
        }

        /// The frame among `windows` that shows the most of `container`; the first of equals.
        static func window(showing container: CGRect, among windows: [CGRect]) -> CGRect? {
            var best: (window: CGRect, area: CGFloat)?
            for window in windows {
                let shown = window.intersection(container)
                let area = shown.isNull ? 0 : shown.width * shown.height
                if best.map({ area > $0.area }) ?? true { best = (window, area) }
            }
            return best?.window
        }

        /// The keyboard, with the strip beneath it unless it floats.
        ///
        /// A docked iPhone keyboard's frame ends above the home indicator and the dictation key.
        private func blockedArea(of keyboard: CGRect) -> CGRect {
            guard let window, keyboard.maxY < window.maxY, window.maxY - keyboard.maxY < keyboard.height / 2 else {
                return keyboard
            }
            return keyboard.union(CGRect(x: keyboard.minX, y: window.maxY, width: keyboard.width, height: 0))
        }

        /// Whether a drag along `axis` in `visible` would pass over `frame`.
        private func crossesDrag(_ frame: CGRect, in visible: CGRect, along axis: ScrollDrag.Axis) -> Bool {
            guard FrameGeometry.isUsable(frame) else { return false }
            let overlap = frame.intersection(visible)
            guard !overlap.isNull, overlap.width >= 1, overlap.height >= 1 else { return false }
            switch axis {
            case .vertical:
                return frame.minX <= visible.midX && frame.maxX >= visible.midX
            case .horizontal:
                return frame.minX <= visible.minX + visible.width * ScrollDrag.startFraction
                    && frame.maxX >= visible.minX + visible.width * ScrollDrag.endFraction
            }
        }

        private static func tallestBand(of visible: CGRect, avoiding obstructions: [CGRect]) -> CGRect {
            var tallest = CGRect(x: visible.minX, y: visible.minY, width: visible.width, height: 0)
            var top = visible.minY
            let bottoms = obstructions.sorted { $0.minY < $1.minY }.map { (minY: $0.minY, maxY: $0.maxY) }
            for obstruction in bottoms + [(minY: visible.maxY, maxY: visible.maxY)] {
                if obstruction.minY - top > tallest.height {
                    tallest.origin.y = top
                    tallest.size.height = obstruction.minY - top
                }
                top = max(top, obstruction.maxY)
            }
            return tallest
        }
    }
#endif
