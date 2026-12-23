#if XCUI_GESTURES
    import SwiftTestCommons
    import XCTest

    /// The window, keyboard, and navigation bar frames a scroll clips its gestures to, read as seldom
    /// as possible.
    ///
    /// The window's frame is read once and again only while it is unusable. The keyboard's is read
    /// before each gesture until it is not on screen, because a scroll can dismiss a keyboard but not
    /// raise one. The bars' are read before every gesture, because a scroll can resize or hide them.
    @MainActor
    struct ScrollViewport {
        private let readWindow: () -> CGRect?
        private let readKeyboard: () -> CGRect?
        private let readBars: () -> [CGRect]
        private(set) var window: CGRect?
        private(set) var keyboard: CGRect?
        private(set) var bars: [CGRect] = []
        private var keyboardMayShow = true

        init(
            window: @escaping () -> CGRect?, keyboard: @escaping () -> CGRect?,
            bars: @escaping () -> [CGRect] = { [] }
        ) {
            readWindow = window
            readKeyboard = keyboard
            readBars = bars
        }

        init(of app: XCUIApplication) {
            self.init(
                window: { try? app.windows.firstMatch.snapshot().frame },
                keyboard: {
                    let keyboard = app.keyboards.firstMatch
                    guard keyboard.exists else { return nil }
                    return try? keyboard.snapshot().frame
                },
                bars: { app.navigationBars.allElementsBoundByIndex.compactMap { try? $0.snapshot().frame } })
        }

        /// Reads whatever can have changed since the last gesture.
        mutating func refresh() {
            if window == nil {
                window = readWindow().flatMap { FrameGeometry.isUsable($0) ? $0 : nil }
            }
            bars = readBars()
            guard keyboardMayShow else { return }
            keyboard = readKeyboard()
            guard let window else { return }
            let visibility = keyboardVisibility(of: keyboard.map { [$0] } ?? [], appFrame: window)
            keyboardMayShow = visibility != .hidden
            if visibility == .hidden { keyboard = nil }
        }
    }
#endif
