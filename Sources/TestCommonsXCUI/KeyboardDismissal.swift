#if canImport(XCTest) && (os(iOS) || os(visionOS))
    import TestCommons
    import XCTest

    /// How ``dismissKeyboard(in:by:timeout:file:line:)`` closes the software keyboard.
    ///
    /// No strategy works everywhere: an iPhone keyboard has no hide key, and the return key
    /// submits the focused field. Pick the one that matches the screen under test.
    ///
    /// ## Topics
    ///
    /// ### Strategies
    /// - ``returnKey(identifiers:)``
    /// - ``hideKey(labels:)``
    /// - ``tapping(_:)``
    ///
    /// ### Defaults
    /// - ``returnKeyIdentifiers``
    /// - ``hideKeyLabels``
    public enum KeyboardDismissal {
        /// Taps the keyboard's return key, found among the on-screen keys by accessibility
        /// identifier, or types a return when no single key matches.
        ///
        /// This submits the focused field. A key that moves focus to the next field, or a field
        /// that takes newlines, keeps the keyboard up, and a number pad has no return key; the
        /// dismissal then fails when the keyboard stays.
        case returnKey(identifiers: [String] = KeyboardDismissal.returnKeyIdentifiers)

        /// Taps the keyboard's own hide key, found among the on-screen keys by accessibility label.
        ///
        /// iPad keyboards have one and iPhone keyboards don't, so on iPhone this fails. The label is
        /// localized: the defaults are English, so pass the label for the language under test.
        case hideKey(labels: [String] = KeyboardDismissal.hideKeyLabels)

        /// Taps an element of the app that ends editing, such as a toolbar Done button.
        case tapping(XCUIElement)

        /// The identifiers the system keyboard gives its return key, for the return key types
        /// `UIReturnKeyType` names in English: return, search, go, done, next, send, join, route
        /// and continue.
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
    /// as not shown; ``dismissKeyboard(in:by:timeout:file:line:)`` looks again instead.
    /// - Parameter app: The application to inspect.
    /// - Returns: Whether any keyboard's frame overlaps the app's frame.
    @MainActor
    public func isKeyboardShown(in app: XCUIApplication) -> Bool {
        keyboardVisibility(in: app, appFrame: app.frame) == .shown
    }

    /// Dismisses the software keyboard and waits until it is off screen.
    ///
    /// Returns at once when no keyboard is on screen. A keyboard that is still sliding in can
    /// read as off screen, so wait for it first when the test just focused a field. Keys are
    /// found among the on-screen keyboard's own keys, read from one snapshot each, and tapped at
    /// the center of that frame, so a key that changes between the look and the tap does not
    /// fail the test. The keyboard counts as gone by its frame, as ``isKeyboardShown(in:)``
    /// judges it; a frame without usable geometry is looked at again until the timeout.
    /// - Parameters:
    ///   - app: The application showing the keyboard.
    ///   - dismissal: How to close the keyboard.
    ///   - timeout: How long, in seconds, to wait for the keyboard's frame to be readable before
    ///     dismissing it, and again for it to leave the screen after.
    ///   - file: The calling test's file.
    ///   - line: The calling test's line.
    /// - Returns: Whether the keyboard is off screen when the call returns.
    @MainActor
    @discardableResult
    public func dismissKeyboard(
        in app: XCUIApplication, by dismissal: KeyboardDismissal, timeout: TimeInterval,
        file: StaticString = #filePath, line: UInt = #line
    ) -> Bool {
        let appFrame = app.frame
        var visibility = KeyboardVisibility.unknown
        _ = poll(timeout: timeout) {
            visibility = keyboardVisibility(in: app, appFrame: appFrame)
            return visibility != .unknown
        }
        switch visibility {
        case .hidden:
            return true
        case .unknown:
            XCTFail(
                "The keyboard's frame was not readable within \(timeout) seconds.\n\(app.keyboards.debugDescription)",
                file: file, line: line)
            return false
        case .shown:
            break
        }
        guard press(dismissal, in: app, appFrame: appFrame, file: file, line: line) else {
            return false
        }
        let gone = poll(timeout: timeout) { keyboardVisibility(in: app, appFrame: appFrame) == .hidden }
        guard gone else {
            XCTFail(
                "The keyboard was still on screen \(timeout) seconds after dismissing it.\n\(app.keyboards.debugDescription)",
                file: file, line: line)
            return false
        }
        return true
    }

    @MainActor
    private func press(
        _ dismissal: KeyboardDismissal, in app: XCUIApplication, appFrame: CGRect,
        file: StaticString, line: UInt
    ) -> Bool {
        switch dismissal {
        case .returnKey(let identifiers):
            let keys = app.keyboards.buttons.matching(NSPredicate(format: "identifier IN %@", identifiers))
            if let frame = singleOnScreenFrame(of: keys, appFrame: appFrame) {
                tap(app, at: frame, appFrame: appFrame)
            } else {
                app.typeText(XCUIKeyboardKey.return.rawValue)
            }
            return true
        case .hideKey(let labels):
            let keys = app.keyboards.buttons.matching(NSPredicate(format: "label IN %@", labels))
            guard let frame = singleOnScreenFrame(of: keys, appFrame: appFrame) else {
                XCTFail(
                    "Found no single on-screen keyboard key labeled \(labels) to hide the keyboard.\n\(app.keyboards.debugDescription)",
                    file: file, line: line)
                return false
            }
            tap(app, at: frame, appFrame: appFrame)
            return true
        case .tapping(let element):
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

    /// The frame of the only element of `query` that is on screen, or nil when there isn't
    /// exactly one. Each element is read from one snapshot, so one that leaves meanwhile is skipped.
    @MainActor
    private func singleOnScreenFrame(of query: XCUIElementQuery, appFrame: CGRect) -> CGRect? {
        let frames = query.allElementsBoundByIndex.compactMap { element in
            try? element.snapshot().frame
        }
        let onScreen = frames.filter { keyboardVisibility(of: [$0], appFrame: appFrame) == .shown }
        return onScreen.count == 1 ? onScreen[0] : nil
    }

    /// Taps the center of `frame`, given in the app's coordinate space; a coordinate tap resolves
    /// no element, so it cannot fail on one that changed since it was read.
    @MainActor
    private func tap(_ app: XCUIApplication, at frame: CGRect, appFrame: CGRect) {
        app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: frame.midX - appFrame.minX, dy: frame.midY - appFrame.minY))
            .tap()
    }

    /// Reads each keyboard from one snapshot and stops at the first one on screen.
    @MainActor
    func keyboardVisibility(in app: XCUIApplication, appFrame: CGRect) -> KeyboardVisibility {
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

#if os(macOS) || os(iOS) || os(visionOS)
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
            if frame.isNull || frame.isInfinite || !frame.origin.x.isFinite || !frame.origin.y.isFinite
                || !frame.width.isFinite || !frame.height.isFinite
            {
                unreadable = true
                continue
            }
            let visible = frame.standardized.intersection(appFrame)
            if !visible.isNull && visible.width >= 1 && visible.height >= 1 {
                return .shown
            }
        }
        return unreadable ? .unknown : .hidden
    }
#endif
