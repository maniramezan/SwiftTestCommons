#if canImport(XCTest) && (os(iOS) || os(visionOS))
    import TestCommons
    import XCTest

    /// How ``dismissKeyboard(in:by:timeout:file:line:)`` closes the software keyboard.
    ///
    /// No way works everywhere: an iPhone keyboard has no hide key, and the return key submits the
    /// focused field. Pick the one that matches the screen under test, or describe your own with
    /// ``init(_:)``.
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
        /// keyboard with a swipe. ``dismissKeyboard(in:by:timeout:file:line:)`` calls `press` once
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
                let keys = app.keyboards.buttons.matching(NSPredicate(format: "identifier IN %@", identifiers))
                if let frame = singleTappableFrame(among: frames(of: keys), appFrame: appFrame) {
                    tap(app, at: frame, appFrame: appFrame)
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
                let keys = app.keyboards.buttons.matching(NSPredicate(format: "label IN %@", labels))
                guard let frame = singleTappableFrame(among: frames(of: keys), appFrame: appFrame) else {
                    XCTFail(
                        "Found no single on-screen keyboard key labeled \(labels) to hide the keyboard.\n\(app.keyboards.debugDescription)",
                        file: file, line: line)
                    return false
                }
                tap(app, at: frame, appFrame: appFrame)
                return true
            }
        }

        /// Taps an element of the app that ends editing, such as a toolbar Done button.
        /// - Parameter element: The element to tap.
        /// - Returns: The dismissal.
        public static func tapping(_ element: XCUIElement) -> KeyboardDismissal {
            KeyboardDismissal { _, _, file, line in
                guard element.isHittableWithFrame else {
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

    /// Whether a software keyboard is on screen.
    ///
    /// A keyboard element can stay in the accessibility tree after the keyboard hides, so its
    /// existence says nothing: only a keyboard whose frame overlaps the app's frame counts. Each
    /// keyboard is read through one snapshot, so a keyboard that leaves the tree while it is read
    /// counts as hidden instead of failing the test. A frame without usable geometry also reads
    /// as not shown; ``waitForKeyboard(in:timeout:file:line:)`` and
    /// ``dismissKeyboard(in:by:timeout:file:line:)`` look again instead.
    /// - Parameter app: The application to inspect.
    /// - Returns: Whether any keyboard's frame overlaps the app's frame.
    @MainActor
    public func isKeyboardShown(in app: XCUIApplication) -> Bool {
        keyboardVisibility(in: app, appFrame: app.frame) == .shown
    }

    /// Waits for the software keyboard to be on screen, reporting failure at the caller.
    ///
    /// Use it after focusing a field: a keyboard that is still sliding in reads as off screen.
    /// The keyboard counts as shown by its frame, as ``isKeyboardShown(in:)`` judges it. A
    /// simulator that has seen a hardware keyboard can keep the software keyboard minimized, and
    /// then it never shows.
    /// - Parameters:
    ///   - app: The application whose field has focus.
    ///   - timeout: The nonnegative wait budget in seconds.
    ///   - file: The calling test's file.
    ///   - line: The calling test's line.
    /// - Returns: Whether the keyboard was on screen before the timeout. False also records a
    ///   test failure.
    @MainActor
    @discardableResult
    public func waitForKeyboard(
        in app: XCUIApplication, timeout: TimeInterval, file: StaticString = #filePath, line: UInt = #line
    ) -> Bool {
        var appFrame = app.frame
        let shown = poll(timeout: timeout) {
            if !FrameGeometry.isUsable(appFrame) { appFrame = app.frame }
            return keyboardVisibility(in: app, appFrame: appFrame) == .shown
        }
        XCTAssertTrue(
            shown,
            "The keyboard was not on screen within \(timeout) seconds; a simulator that has seen a hardware keyboard can keep it minimized.\n\(app.keyboards.debugDescription)",
            file: file, line: line)
        return shown
    }

    /// Dismisses the software keyboard and waits until it is off screen.
    ///
    /// Returns at once when no keyboard is on screen, so after focusing a field, wait for the
    /// keyboard with ``waitForKeyboard(in:timeout:file:line:)`` first. Keys are found among the
    /// on-screen keyboard's own keys, read from one snapshot each, and tapped at the center of
    /// that frame, so a key that changes between the look and the tap does not fail the test. The
    /// keyboard counts as gone by its frame, as ``isKeyboardShown(in:)`` judges it; a frame
    /// without usable geometry, the keyboard's or the app's, is looked at again until the timeout.
    /// - Parameters:
    ///   - app: The application showing the keyboard.
    ///   - dismissal: How to close the keyboard.
    ///   - timeout: How long, in seconds, to wait for the frames to be readable before dismissing
    ///     the keyboard, and again for it to leave the screen after.
    ///   - file: The calling test's file.
    ///   - line: The calling test's line.
    /// - Returns: Whether the keyboard is off screen when the call returns. False also records a
    ///   test failure.
    @MainActor
    @discardableResult
    public func dismissKeyboard(
        in app: XCUIApplication, by dismissal: KeyboardDismissal, timeout: TimeInterval,
        file: StaticString = #filePath, line: UInt = #line
    ) -> Bool {
        var appFrame = app.frame
        var visibility = KeyboardVisibility.unknown
        _ = poll(timeout: timeout) {
            if !FrameGeometry.isUsable(appFrame) { appFrame = app.frame }
            visibility = keyboardVisibility(in: app, appFrame: appFrame)
            return visibility != .unknown
        }
        switch visibility {
        case .hidden:
            return true
        case .unknown:
            let unreadable = FrameGeometry.isUsable(appFrame) ? "keyboard's" : "app's"
            XCTFail(
                "The \(unreadable) frame was not readable within \(timeout) seconds.\n\(app.keyboards.debugDescription)",
                file: file, line: line)
            return false
        case .shown:
            break
        }
        guard dismissal.press(app, appFrame, file, line) else {
            return false
        }
        let gone = poll(timeout: timeout) { keyboardVisibility(in: app, appFrame: appFrame) == .hidden }
        XCTAssertTrue(
            gone,
            "The keyboard was still on screen \(timeout) seconds after dismissing it.\n\(app.keyboards.debugDescription)",
            file: file, line: line)
        return gone
    }

    /// The frames of the elements of `query`, each read from one snapshot, skipping any that left.
    @MainActor
    private func frames(of query: XCUIElementQuery) -> [CGRect] {
        query.allElementsBoundByIndex.compactMap { element in
            try? element.snapshot().frame
        }
    }

    /// Taps the center of `frame`, given in the app's coordinate space. A coordinate tap resolves
    /// no element, so it cannot fail on one that changed since it was read.
    @MainActor
    private func tap(_ app: XCUIApplication, at frame: CGRect, appFrame: CGRect) {
        app.coordinate(withNormalizedOffset: .zero).withOffset(tapOffset(of: frame, in: appFrame)).tap()
    }

    /// Reads each keyboard from one snapshot and stops at the first one on screen.
    @MainActor
    private func keyboardVisibility(in app: XCUIApplication, appFrame: CGRect) -> KeyboardVisibility {
        var frames: [CGRect] = []
        for keyboard in app.keyboards.allElementsBoundByIndex {
            guard let frame = try? keyboard.snapshot().frame else { continue }
            if keyboardVisibility(of: [frame], appFrame: appFrame) == .shown {
                return .shown
            }
            frames.append(frame)
        }
        return keyboardVisibility(of: frames, appFrame: appFrame)
    }
#endif
