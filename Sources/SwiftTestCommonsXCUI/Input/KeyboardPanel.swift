#if XCUI_GESTURES
    import CoreGraphics
    import SwiftTestCommons

    extension ElementNode {
        /// The panel in this window that holds `keyboard` along with whatever is attached above its
        /// keys, such as an input accessory view or typing suggestions.
        ///
        /// The keyboard's own element covers only its keys. UIKit draws the rest beside it, in one or
        /// more windows whose panel starts below the window's top. Returns nil for a window that
        /// shows neither the keyboard nor its input view, such as the app's own.
        /// - Parameters:
        ///   - keyboard: The keyboard's frame, in the coordinates of `screen`.
        ///   - screen: The app's window. Frames that lie sideways to it are turned.
        func keyboardPanel(around keyboard: CGRect, in screen: CGRect) -> CGRect? {
            guard holdsKeyboard(keyboard, in: screen) else { return nil }
            let top = KeyboardRotation.upright(frame, in: screen).minY + 1
            return outermostFrame(around: keyboard, below: top, in: screen)
        }

        /// The identifier UIKit gives the view that holds the keyboard's place in the app's own windows.
        static let inputViewIdentifier = "inputView"

        private func holdsKeyboard(_ keyboard: CGRect, in screen: CGRect) -> Bool {
            let frame = KeyboardRotation.upright(frame, in: screen)
            let isHolder = kind == .keyboard || identifier == Self.inputViewIdentifier
            if isHolder && FrameGeometry.contains(keyboard, in: frame, tolerance: 1) { return true }
            return children.contains { $0.holdsKeyboard(keyboard, in: screen) }
        }

        private func outermostFrame(around keyboard: CGRect, below top: CGFloat, in screen: CGRect) -> CGRect? {
            let frame = KeyboardRotation.upright(frame, in: screen)
            if frame.minY > top && FrameGeometry.contains(keyboard, in: frame, tolerance: 1) { return frame }
            return children.lazy.compactMap { $0.outermostFrame(around: keyboard, below: top, in: screen) }.first
        }
    }
#endif
