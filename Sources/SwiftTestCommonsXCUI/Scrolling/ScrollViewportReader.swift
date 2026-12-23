#if XCUI_GESTURES
    import SwiftTestCommons
    import XCTest

    /// Reads the ``ScrollViewport`` a scroll plans its gestures in, as seldom as possible.
    ///
    /// The windows' frames are read once and again only while none is usable. The keyboard's is read
    /// before each gesture until it is not on screen, because a scroll can dismiss a keyboard but not
    /// raise one. The bars' are read before every gesture, because a scroll can resize or hide them.
    @MainActor
    struct ScrollViewportReader {
        private let readWindows: () -> [CGRect]
        private let readKeyboard: (_ window: CGRect) -> KeyboardVisibility
        private let readBars: () -> [CGRect]
        private var windows: [CGRect] = []
        private var keyboardMayShow = true

        init(
            windows: @escaping () -> [CGRect], keyboard: @escaping (_ window: CGRect) -> KeyboardVisibility,
            bars: @escaping () -> [CGRect]
        ) {
            readWindows = windows
            readKeyboard = keyboard
            readBars = bars
        }

        init(of app: XCUIApplication) {
            let barTypes: [XCUIElement.ElementType] = [.navigationBar, .toolbar, .tabBar]
            let bars = app.descendants(matching: .any).matching(
                NSPredicate(format: "elementType IN %@", barTypes.map(\.rawValue)))
            self.init(
                windows: { snapshotFrames(of: app.windows) },
                keyboard: { app.keyboardVisibility(appFrame: $0) },
                bars: { snapshotFrames(of: bars) })
        }

        /// The window that shows the most of `container`, or nil when none could be read.
        mutating func window(showing container: CGRect) -> CGRect? {
            if windows.isEmpty { windows = readWindows().filter(FrameGeometry.isUsable) }
            return ScrollViewport.window(showing: container, among: windows)
        }

        /// Reads whatever can have changed since the last gesture.
        mutating func viewport(around container: CGRect) -> ScrollViewport {
            guard let window = window(showing: container) else { return ScrollViewport(bars: readBars()) }
            // A toolbar attached to the keyboard lies the way the keyboard does.
            let bars = readBars().map { KeyboardRotation.upright($0, in: window) }
            guard keyboardMayShow else { return ScrollViewport(window: window, bars: bars) }
            let keyboard = readKeyboard(window)
            keyboardMayShow = keyboard != .hidden
            return ScrollViewport(window: window, keyboard: keyboard.frame, bars: bars)
        }
    }
#endif
