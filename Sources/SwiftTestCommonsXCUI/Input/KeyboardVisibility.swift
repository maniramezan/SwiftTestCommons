#if XCUI_GESTURES
    import CoreGraphics
    import SwiftTestCommons

    /// What the keyboards' frames say about the software keyboard.
    enum KeyboardVisibility: Equatable {
        /// A keyboard is on screen, with its frame in the app's coordinates.
        case shown(CGRect)
        case hidden
        /// A frame, or the app's frame, has no usable geometry, so the answer needs another look.
        case unknown

        var isShown: Bool { frame != nil }

        /// The frame of a keyboard on screen.
        var frame: CGRect? {
            guard case .shown(let frame) = self else { return nil }
            return frame
        }
    }

    /// Judges the keyboard from its frames and the app's frame.
    ///
    /// A keyboard overlapping the app by at least one point in each direction is shown. A hidden
    /// keyboard keeps a frame below the app or an empty one. A null, infinite or non-finite frame,
    /// as an accessibility snapshot sometimes reports, says nothing, so it is unknown unless
    /// another keyboard is shown. A frame that lies sideways to the app is turned first.
    func keyboardVisibility(of frames: [CGRect], appFrame: CGRect) -> KeyboardVisibility {
        guard FrameGeometry.isUsable(appFrame) else { return .unknown }
        var unreadable = false
        for frame in frames {
            guard hasGeometry(frame) else {
                unreadable = true
                continue
            }
            let upright = KeyboardRotation.upright(frame.standardized, in: appFrame)
            let visible = upright.intersection(appFrame)
            if !visible.isNull && visible.width >= 1 && visible.height >= 1 {
                return .shown(upright)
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

    /// `keys` in the app's coordinates. Keys lie the way their keyboard does, so its frame tells how
    /// to turn them.
    func uprightKeyFrames(_ keys: [CGRect], of keyboards: [CGRect], appFrame: CGRect) -> [CGRect] {
        guard let rotation = keyboards.lazy.compactMap({ KeyboardRotation(of: $0, in: appFrame) }).first else {
            return keys
        }
        return keys.map { rotation.apply(to: $0, in: appFrame) }
    }

    private func hasGeometry(_ frame: CGRect) -> Bool {
        !frame.isNull && !frame.isInfinite && frame.origin.x.isFinite && frame.origin.y.isFinite
            && frame.width.isFinite && frame.height.isFinite
    }
#endif
