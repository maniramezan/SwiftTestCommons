#if XCUI_GESTURES
    import CoreGraphics
    import TestCommons

    /// What the keyboards' frames say about the software keyboard.
    enum KeyboardVisibility: Equatable {
        case shown
        case hidden
        /// A frame, or the app's frame, has no usable geometry, so the answer needs another look.
        case unknown
    }

    /// Judges the keyboard from its frames and the app's frame.
    ///
    /// A keyboard overlapping the app by at least one point in each direction is shown. A hidden
    /// keyboard keeps a frame below the app or an empty one. A null, infinite or non-finite frame,
    /// as an accessibility snapshot sometimes reports, says nothing, so it is unknown unless
    /// another keyboard is shown.
    func keyboardVisibility(of frames: [CGRect], appFrame: CGRect) -> KeyboardVisibility {
        guard FrameGeometry.isUsable(appFrame) else { return .unknown }
        var unreadable = false
        for frame in frames {
            guard hasGeometry(frame) else {
                unreadable = true
                continue
            }
            let visible = KeyboardRotation.upright(frame.standardized, in: appFrame).intersection(appFrame)
            if !visible.isNull && visible.width >= 1 && visible.height >= 1 {
                return .shown
            }
        }
        return unreadable ? .unknown : .hidden
    }

    /// The one frame among `frames` that has an area and whose center lies within the app, or nil
    /// when there isn't exactly one.
    ///
    /// A tap lands at the center, so a key that is only partly on screen with its center outside
    /// the app does not count, nor does a key of a hidden keyboard that keeps an empty frame.
    func singleTappableFrame(among frames: [CGRect], appFrame: CGRect) -> CGRect? {
        guard FrameGeometry.isUsable(appFrame) else { return nil }
        let tappable = frames.filter { frame in
            FrameGeometry.isUsable(frame) && appFrame.contains(CGPoint(x: frame.midX, y: frame.midY))
        }
        return tappable.count == 1 ? tappable[0] : nil
    }

    /// The offset from the app's top-left corner to the center of `frame`, both given in screen
    /// coordinates.
    func tapOffset(of frame: CGRect, in appFrame: CGRect) -> CGVector {
        CGVector(dx: frame.midX - appFrame.minX, dy: frame.midY - appFrame.minY)
    }

    private func hasGeometry(_ frame: CGRect) -> Bool {
        !frame.isNull && !frame.isInfinite && frame.origin.x.isFinite && frame.origin.y.isFinite
            && frame.width.isFinite && frame.height.isFinite
    }
#endif
