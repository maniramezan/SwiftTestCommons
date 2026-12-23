#if XCUI_GESTURES
    import Foundation
    import SwiftTestCommons

    enum ScrollRegion {
        static func visible(
            container: CGRect, window: CGRect, keyboard: CGRect?, bars: [CGRect], axis: ScrollDrag.Axis
        ) -> CGRect? {
            let viewport = container.intersection(window)
            guard FrameGeometry.isUsable(viewport) else { return nil }
            func crossesDrag(_ frame: CGRect) -> Bool {
                axis == .horizontal || (frame.minX <= viewport.midX && frame.maxX >= viewport.midX)
            }
            let top = bars.filter { bar in
                FrameGeometry.isUsable(bar) && FrameGeometry.overlaps(bar, viewport)
                    && crossesDrag(bar) && bar.midY < viewport.midY && bar.maxY < viewport.maxY
            }.map(\.maxY).reduce(viewport.minY, max)
            var bottom = viewport.maxY
            if let keyboard, keyboardVisibility(of: [keyboard], appFrame: viewport) == .shown,
                crossesDrag(keyboard)
            {
                bottom = keyboard.standardized.minY
            }
            guard bottom > top else { return nil }
            return CGRect(x: viewport.minX, y: top, width: viewport.width, height: bottom - top)
        }
    }
#endif
