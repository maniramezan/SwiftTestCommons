#if XCUI_GESTURES
    import SwiftTestCommons
    import XCTest

    /// Reads the ``ScrollViewport`` a scroll plans its gestures in, as seldom as possible.
    ///
    /// The windows' frames are read once and again only while none is usable. The keyboard's is read
    /// before each gesture until it is off screen twice in a row, because a scroll can dismiss a keyboard
    /// but not raise one. One look is not enough: a keyboard still sliding in is off screen too. The bars' are read before every gesture, because a scroll can resize or hide them.
    @MainActor
    struct ScrollViewportReader {
        private let readWindows: () -> [CGRect]
        private let readKeyboard: (_ window: CGRect) -> KeyboardVisibility
        private let readPanel: (_ keyboard: CGRect, _ window: CGRect) -> CGRect
        private let readBars: () -> [CGRect]
        private var windows: [CGRect] = []
        private var hiddenKeyboardReads = 0

        init(
            windows: @escaping () -> [CGRect], keyboard: @escaping (_ window: CGRect) -> KeyboardVisibility,
            panel: @escaping (_ keyboard: CGRect, _ window: CGRect) -> CGRect = { keyboard, _ in keyboard },
            bars: @escaping () -> [CGRect]
        ) {
            readWindows = windows
            readKeyboard = keyboard
            readPanel = panel
            readBars = bars
        }

        init(of app: XCUIApplication) {
            let barTypes: [XCUIElement.ElementType] = [.navigationBar, .toolbar, .tabBar]
            let bars = app.descendants(matching: .any).matching(
                NSPredicate(format: "elementType IN %@", barTypes.map(\.rawValue)))
            self.init(
                windows: { snapshotFrames(of: app.windows) },
                keyboard: { app.keyboardVisibility(appFrame: $0) },
                panel: { Self.panel(around: $0, in: $1, of: app) },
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
            guard hiddenKeyboardReads < 2 else { return ScrollViewport(window: window, bars: bars) }
            let keyboard = readKeyboard(window)
            hiddenKeyboardReads = keyboard == .hidden ? hiddenKeyboardReads + 1 : 0
            let panel = keyboard.frame.map { readPanel($0, window) }
            return ScrollViewport(window: window, keyboard: panel, bars: bars)
        }

        /// The keyboard's frame with an input accessory view and typing suggestions above its keys.
        private static func panel(around keyboard: CGRect, in window: CGRect, of app: XCUIApplication) -> CGRect {
            let windows = [
                app.windows.containing(.keyboard, identifier: nil),
                app.windows.containing(.any, identifier: ElementNode.inputViewIdentifier),
            ]
            return windows.flatMap(\.allElementsBoundByIndex)
                .compactMap { (try? $0.snapshot()).map(ElementNode.init)?.keyboardPanel(around: keyboard, in: window) }
                .reduce(keyboard) { $0.union($1) }
        }
    }
#endif
