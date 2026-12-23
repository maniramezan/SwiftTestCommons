#if XCUI_GESTURES
    import TestCommons
    import XCTest

    /// The window, keyboard, and navigation bar frames a scroll clips its gestures to, read as seldom
    /// as possible.
    ///
    /// The window's frame is read once and again only while it is unusable. The keyboard's is read
    /// before each gesture until it is off screen twice in a row, because a scroll can dismiss a keyboard
    /// but not raise one. One look is not enough: a keyboard still sliding in is off screen too. The
    /// bars' are read before every gesture, because a scroll can resize or hide them.
    @MainActor
    struct ScrollViewport {
        private let readWindow: () -> CGRect?
        private let readKeyboard: () -> CGRect?
        private let readPanel: (_ keyboard: CGRect, _ window: CGRect) -> CGRect
        private let readBars: () -> [CGRect]
        private(set) var window: CGRect?
        private(set) var keyboard: CGRect?
        private(set) var bars: [CGRect] = []
        private var hiddenKeyboardReads = 0

        init(
            window: @escaping () -> CGRect?, keyboard: @escaping () -> CGRect?,
            panel: @escaping (_ keyboard: CGRect, _ window: CGRect) -> CGRect = { keyboard, _ in keyboard },
            bars: @escaping () -> [CGRect] = { [] }
        ) {
            readWindow = window
            readKeyboard = keyboard
            readPanel = panel
            readBars = bars
        }

        init(of app: XCUIApplication) {
            self.init(
                window: { try? app.windows.firstMatch.snapshot().frame },
                keyboard: {
                    let keyboard = app.keyboards.firstMatch
                    return keyboard.exists ? try? keyboard.snapshot().frame : nil
                },
                panel: { Self.panel(around: $0, in: $1, of: app) },
                bars: { app.navigationBars.allElementsBoundByIndex.compactMap { try? $0.snapshot().frame } })
        }

        /// Reads whatever can have changed since the last gesture.
        mutating func refresh() {
            if window == nil {
                window = readWindow().flatMap { FrameGeometry.isUsable($0) ? $0 : nil }
            }
            bars = readBars()
            guard hiddenKeyboardReads < 2 else { return }
            keyboard = readKeyboard()
            guard let window else { return }
            keyboard = keyboard.map { KeyboardRotation.upright($0, in: window) }
            let visibility = keyboardVisibility(of: keyboard.map { [$0] } ?? [], appFrame: window)
            hiddenKeyboardReads = visibility == .hidden ? hiddenKeyboardReads + 1 : 0
            switch visibility {
            case .shown: keyboard = keyboard.map { readPanel($0, window) }
            case .hidden: keyboard = nil
            case .unknown: break
            }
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
