#if XCUI_GESTURES
    import XCTest

    /// How ``XCUIAutomation/XCUIApplication/dismissKeyboard(by:timeout:file:line:)`` closes the software keyboard.
    ///
    /// No way works everywhere: an iPhone keyboard has no hide key, and the return key submits the
    /// focused field. Pick the one that matches the screen under test, or describe your own with
    /// ``init(_:)``.
    ///
    /// Available on iOS, iPadOS, Mac Catalyst, and visionOS.
    ///
    /// ## Topics
    ///
    /// ### Built-in dismissals
    /// - ``returnKey(identifiers:)``
    /// - ``hideKey(labels:)``
    /// - ``tapping(_:)``
    ///
    /// ### Custom dismissals
    /// - ``init(_:)``
    ///
    /// ### Defaults
    /// - ``returnKeyIdentifiers``
    /// - ``hideKeyLabels``
    @available(macOS, unavailable, message: "macOS has no software keyboard.")
    @available(watchOS, unavailable, message: "watchOS keyboards are not supported.")
    public struct KeyboardDismissal: Sendable {
        /// Presses whatever closes the keyboard, recording its own failure when it can't.
        let press: @MainActor (_ app: XCUIApplication, _ appFrame: CGRect, _ file: StaticString, _ line: UInt) -> Bool

        private init(
            press:
                @escaping @MainActor (
                    _ app: XCUIApplication, _ appFrame: CGRect, _ file: StaticString, _ line: UInt
                ) -> Bool
        ) {
            self.press = press
        }

        /// Describes a dismissal performed by `press`.
        ///
        /// Use it for a screen none of the built-in dismissals fit, such as one that closes the
        /// keyboard with a swipe. ``XCUIAutomation/XCUIApplication/dismissKeyboard(by:timeout:file:line:)`` calls `press` once
        /// the keyboard is on screen, then waits for the keyboard to leave.
        /// - Parameter press: Presses whatever closes the keyboard in `app`, and returns whether it
        ///   found something to press. Returning false records a test failure.
        public init(_ press: @escaping @MainActor (_ app: XCUIApplication) -> Bool) {
            self.init { app, _, file, line in
                guard press(app) else {
                    XCTFail(
                        "The keyboard dismissal found nothing to press.\n\(app.keyboards.debugDescription)",
                        file: file, line: line)
                    return false
                }
                return true
            }
        }

        /// Taps the keyboard's return key, found among the on-screen keyboard's keys by
        /// accessibility identifier, or types a return when no single key matches.
        ///
        /// This submits the focused field. A key that moves focus to the next field, or a field
        /// that takes newlines, keeps the keyboard up, and a number pad has no return key; the
        /// dismissal then fails when the keyboard stays.
        /// - Parameter identifiers: The identifiers the return key may have.
        /// - Returns: The dismissal.
        public static func returnKey(identifiers: [String] = returnKeyIdentifiers) -> KeyboardDismissal {
            KeyboardDismissal { app, appFrame, _, _ in
                let keys = app.keyFrames(
                    matching: NSPredicate(format: "identifier IN %@", identifiers), appFrame: appFrame)
                if let frame = singleTappableFrame(among: keys, appFrame: appFrame) {
                    app.tapCenter(of: frame, appFrame: appFrame)
                } else {
                    app.typeText(XCUIKeyboardKey.return.rawValue)
                }
                return true
            }
        }

        /// Taps the keyboard's own hide key, found among the on-screen keyboard's keys by
        /// accessibility label.
        ///
        /// iPad keyboards have one and iPhone keyboards don't, so on iPhone this fails. The label is
        /// localized: the default is English, so pass the label for the language under test.
        /// - Parameter labels: The labels the hide key may have.
        /// - Returns: The dismissal.
        public static func hideKey(labels: [String] = hideKeyLabels) -> KeyboardDismissal {
            KeyboardDismissal { app, appFrame, file, line in
                let keys = app.keyFrames(matching: NSPredicate(format: "label IN %@", labels), appFrame: appFrame)
                guard let frame = singleTappableFrame(among: keys, appFrame: appFrame) else {
                    XCTFail(
                        "Found no single on-screen keyboard key labeled \(labels) to hide the keyboard.\n\(app.keyboards.debugDescription)",
                        file: file, line: line)
                    return false
                }
                app.tapCenter(of: frame, appFrame: appFrame)
                return true
            }
        }

        /// Taps an element of the app that ends editing, such as a toolbar Done button.
        /// - Parameter element: The element to tap.
        /// - Returns: The dismissal.
        public static func tapping(_ element: XCUIElement) -> KeyboardDismissal {
            KeyboardDismissal { _, appFrame, file, line in
                guard element.isSafelyHittable(within: appFrame) else {
                    XCTFail(
                        "The element to tap to dismiss the keyboard is not hittable.\n\(element.debugDescription)",
                        file: file, line: line)
                    return false
                }
                element.tap()
                return true
            }
        }

        /// The identifiers the system keyboard may give its return key, one for each return key
        /// type `UIReturnKeyType` names in English: return, search, go, done, next, send, join,
        /// route and continue.
        ///
        /// This package's tests confirm Return and Search; the others are assumed to follow the
        /// same naming.
        public static let returnKeyIdentifiers: [String] = [
            "Return", "Search", "Go", "Done", "Next", "Send", "Join", "Route", "Continue",
        ]

        /// The English label of the iPad keyboard's hide key.
        public static let hideKeyLabels: [String] = ["Hide keyboard"]
    }
#endif
