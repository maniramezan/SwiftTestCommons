#if canImport(XCTest) && (os(iOS) || os(visionOS))
    import XCTest

    /// The return-key identifiers ``dismissKeyboard(in:usingReturnKey:timeout:returnKeyIdentifiers:hideKeyboardLabels:file:line:)``
    /// looks for by default, one per `UIReturnKeyType` the system keyboard shows.
    public let defaultReturnKeyIdentifiers: [String] = [
        "Return", "Search", "Go", "Done", "Next", "Send", "Join", "Route", "Continue",
    ]

    /// The labels of the control that hides the keyboard where the system provides one, such as on iPad.
    public let defaultHideKeyboardLabels: [String] = ["Hide keyboard", "Dismiss keyboard"]

    /// Whether a software keyboard is on screen.
    ///
    /// A keyboard element can stay in the accessibility tree after the keyboard hides, so its
    /// existence says nothing. Only a keyboard whose frame overlaps the app's frame counts.
    /// Each keyboard is read through a snapshot, so one that leaves the tree while it is being
    /// read counts as hidden instead of failing the test.
    /// - Parameter app: The application to inspect.
    /// - Returns: Whether any keyboard's frame overlaps the app's frame.
    @MainActor
    public func isKeyboardShown(in app: XCUIApplication) -> Bool {
        let frames = app.keyboards.allElementsBoundByIndex.compactMap { keyboard in
            try? keyboard.snapshot().frame
        }
        return keyboardIsOnScreen(keyboardFrames: frames, screen: app.frame)
    }

    /// Dismisses the software keyboard and waits until it is off screen.
    ///
    /// Does nothing when no keyboard is on screen. With `usingReturnKey`, taps the keyboard's
    /// single return key whose identifier is in `returnKeyIdentifiers`, or types a return when
    /// there isn't exactly one; this also submits the focused field. Otherwise taps the single
    /// enabled control labeled with one of `hideKeyboardLabels`, and fails when there is none,
    /// as on iPhone, where only the return key or a tap outside the field closes the keyboard.
    /// The keyboard counts as gone by its frame, as ``isKeyboardShown(in:)`` judges it.
    /// - Parameters:
    ///   - app: The application showing the keyboard.
    ///   - usingReturnKey: Whether to press the return key instead of the hide-keyboard control.
    ///   - timeout: How long, in seconds, to wait for the keyboard to leave the screen.
    ///   - returnKeyIdentifiers: The accessibility identifiers that mark the return key.
    ///   - hideKeyboardLabels: The accessibility labels of the control that hides the keyboard.
    ///   - file: The calling test's file.
    ///   - line: The calling test's line.
    /// - Returns: Whether the keyboard is off screen when the call returns.
    @MainActor
    @discardableResult
    public func dismissKeyboard(
        in app: XCUIApplication, usingReturnKey: Bool = false, timeout: TimeInterval,
        returnKeyIdentifiers: [String] = defaultReturnKeyIdentifiers,
        hideKeyboardLabels: [String] = defaultHideKeyboardLabels,
        file: StaticString = #filePath, line: UInt = #line
    ) -> Bool {
        guard isKeyboardShown(in: app) else { return true }
        if usingReturnKey {
            let returnKeys = app.keyboards.buttons.matching(
                NSPredicate(format: "identifier IN %@", returnKeyIdentifiers))
            if returnKeys.count == 1, returnKeys.element.isHittable {
                returnKeys.element.tap()
            } else {
                app.typeText(XCUIKeyboardKey.return.rawValue)
            }
        } else {
            let controls = app.buttons.matching(
                NSPredicate(format: "label IN %@ AND enabled == true", hideKeyboardLabels))
            guard controls.count == 1 else {
                XCTFail(
                    "Found \(controls.count) controls labeled \(hideKeyboardLabels) to hide the keyboard; expected one.",
                    file: file, line: line)
                return false
            }
            controls.element.tap()
        }
        let deadline = Date().addingTimeInterval(timeout)
        while isKeyboardShown(in: app), Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
        guard !isKeyboardShown(in: app) else {
            XCTFail("The keyboard was still on screen \(timeout) seconds after dismissing it.", file: file, line: line)
            return false
        }
        return true
    }
#endif

#if os(macOS) || os(iOS) || os(visionOS)
    import CoreGraphics

    /// Whether any of `keyboardFrames` covers at least one point of `screen`.
    ///
    /// A hidden keyboard keeps a frame below the screen or an empty one, so only an overlap counts.
    func keyboardIsOnScreen(keyboardFrames: [CGRect], screen: CGRect) -> Bool {
        keyboardFrames.contains { frame in
            let visible = frame.standardized.intersection(screen)
            return !visible.isNull && visible.width >= 1 && visible.height >= 1
        }
    }
#endif
