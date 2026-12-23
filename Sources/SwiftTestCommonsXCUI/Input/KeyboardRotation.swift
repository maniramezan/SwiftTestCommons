#if XCUI_GESTURES
    import CoreGraphics

    /// Turns keyboard frames given in portrait screen coordinates to match a landscape window.
    ///
    /// iOS 26 simulators report the keyboard and everything in its window as if the device were
    /// upright, while the app's own elements follow the interface. iOS 27 reports both alike.
    enum KeyboardRotation: CaseIterable {
        /// The portrait screen's leading edge is the window's bottom.
        case leadingEdgeDown
        /// The portrait screen's trailing edge is the window's bottom.
        case trailingEdgeDown

        /// The rotation `keyboard` needs, or nil when it already fits `window`.
        ///
        /// Only a frame taller than a landscape window that fits it lying on its side needs one. A
        /// keyboard sits or hides at the bottom, so the rotation that puts it lower is the right one.
        init?(of keyboard: CGRect, in window: CGRect) {
            guard window.width > window.height, keyboard.height > window.height,
                keyboard.height <= window.width, keyboard.width <= window.height,
                let lowest = Self.allCases.max(by: {
                    $0.apply(to: keyboard, in: window).maxY < $1.apply(to: keyboard, in: window).maxY
                })
            else { return nil }
            self = lowest
        }

        /// `frame`, given in portrait screen coordinates, in those of the landscape `window`.
        func apply(to frame: CGRect, in window: CGRect) -> CGRect {
            let origin =
                switch self {
                case .leadingEdgeDown:
                    CGPoint(x: window.minX + frame.minY, y: window.maxY - frame.maxX)
                case .trailingEdgeDown:
                    CGPoint(x: window.maxX - frame.maxY, y: window.minY + frame.minX)
                }
            return CGRect(origin: origin, size: CGSize(width: frame.height, height: frame.width))
        }

        /// `keyboard` in the coordinates of `window`, rotated only when it needs to be.
        static func upright(_ keyboard: CGRect, in window: CGRect) -> CGRect {
            KeyboardRotation(of: keyboard, in: window)?.apply(to: keyboard, in: window) ?? keyboard
        }
    }
#endif
