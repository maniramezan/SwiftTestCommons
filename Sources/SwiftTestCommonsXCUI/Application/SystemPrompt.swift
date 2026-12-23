#if XCUI_AUTOMATION
    import XCTest

    /// A system prompt that can cover the app under test, and how to answer it.
    ///
    /// Pass prompts to the `answering:` parameter of any wait. A prompt is looked for in the app
    /// under test, where a remote sheet can surface in its hierarchy, and in the process that owns it
    /// while that process runs. For a wait on an element the app under test is `XCUIApplication()`,
    /// which needs the UI test target's Target Application; name another app with
    /// ``appearing(in:)``.
    ///
    /// Prompts follow the device's language, not the app's `-AppleLanguages`. Titles and button
    /// labels are compared as written, so pass the ones for the device's language.
    ///
    /// ## Topics
    ///
    /// ### Known prompts
    /// - ``savePassword``
    /// - ``permission(containing:pressing:)``
    ///
    /// ### Describing a prompt
    /// - ``init(name:ownerBundleIdentifier:titles:buttonLabels:)``
    /// - ``init(name:ownerBundleIdentifier:answer:)``
    /// - ``appearing(in:)``
    ///
    /// ### Inspecting a prompt
    /// - ``name``
    /// - ``ownerBundleIdentifier``
    public struct SystemPrompt: Sendable {
        /// A short name for the prompt, used in activity names.
        public let name: String

        /// The bundle identifier of the process that draws the prompt.
        public let ownerBundleIdentifier: String

        let answer: @MainActor (_ host: XCUIApplication) -> Bool
        let app: XCUIApplication?

        /// Describes a prompt answered by pressing one of `buttonLabels`.
        ///
        /// The prompt is a sheet or alert whose own label satisfies one of `titles`, so the app's
        /// other sheets are not pressed; with no titles nothing matches.
        ///
        /// Unavailable on tvOS, which has no taps; describe the answer with
        /// ``init(name:ownerBundleIdentifier:answer:)`` there.
        /// - Parameters:
        ///   - name: A short name for the prompt, used in activity names.
        ///   - ownerBundleIdentifier: The bundle identifier of the process that draws the prompt.
        ///   - titles: How to recognize the prompt's title, in the device's language.
        ///   - buttonLabels: The labels of the buttons to press, in the order to try them.
        @available(tvOS, unavailable, message: "tvOS has no taps; use init(name:ownerBundleIdentifier:answer:).")
        public init(name: String, ownerBundleIdentifier: String, titles: [TextMatch], buttonLabels: [String]) {
            self.init(name: name, ownerBundleIdentifier: ownerBundleIdentifier) { host in
                pressPromptButton(in: host, name: name, titles: titles, buttonLabels: buttonLabels)
            }
        }

        /// Describes a prompt answered by `answer`.
        /// - Parameters:
        ///   - name: A short name for the prompt, used in activity names.
        ///   - ownerBundleIdentifier: The bundle identifier of the process that draws the prompt.
        ///   - answer: Answers the prompt if it shows in `host`, and returns whether it did. It is
        ///     called for the app under test and for the owner while it runs; it must not assert.
        public init(
            name: String, ownerBundleIdentifier: String,
            answer: @escaping @MainActor (_ host: XCUIApplication) -> Bool
        ) {
            self.init(name: name, ownerBundleIdentifier: ownerBundleIdentifier, answer: answer, app: nil)
        }

        private init(
            name: String, ownerBundleIdentifier: String,
            answer: @escaping @MainActor (_ host: XCUIApplication) -> Bool, app: XCUIApplication?
        ) {
            self.name = name
            self.ownerBundleIdentifier = ownerBundleIdentifier
            self.answer = answer
            self.app = app
        }

        /// This prompt, looked for in `app` instead of `XCUIApplication()`.
        ///
        /// Use it when the test launches its app with `XCUIApplication(bundleIdentifier:)`, or
        /// when the UI test target names no Target Application.
        /// - Parameter app: The app the prompt can cover.
        /// - Returns: The same prompt, looked for in `app` and its owner.
        public func appearing(in app: XCUIApplication) -> SystemPrompt {
            SystemPrompt(name: name, ownerBundleIdentifier: ownerBundleIdentifier, answer: answer, app: app)
        }

        /// Apple's prompt to save or update a password, or to sign in to an Apple Account, answered
        /// with "Not Now" or the like, never "Save".
        ///
        /// Safari's view service draws it over the app after a credential form submits. Its titles
        /// and buttons are the English ones, so run on an English device or describe your own
        /// prompt. Pass it only to waits right after a credential form submits: an app alert titled
        /// like it, with one of its buttons, would be answered too.
        ///
        /// Available on iOS and iPadOS only, where the system shows this prompt.
        @available(macOS, unavailable, message: "Only iOS and iPadOS show this prompt.")
        @available(macCatalyst, unavailable, message: "Only iOS and iPadOS show this prompt.")
        @available(tvOS, unavailable, message: "Only iOS and iPadOS show this prompt.")
        @available(visionOS, unavailable, message: "Only iOS and iPadOS show this prompt.")
        @available(watchOS, unavailable, message: "Only iOS and iPadOS show this prompt.")
        public static let savePassword = SystemPrompt(
            name: "Save Password",
            ownerBundleIdentifier: "com.apple.SafariViewService",
            titles: [
                "Save Password", "Save this password", "Would you like to save this password",
                "Update Password", "Update saved password", "Sign in to Apple Account",
            ].map { .hasPrefix($0, caseInsensitive: true) },
            buttonLabels: ["Not Now", "Cancel", "No Thanks", "Don't Save"])

        /// A permission alert, such as for the camera or notifications, answered with the first of
        /// `buttonLabels` it has.
        ///
        /// The alert's title begins with the app's name, so match a part of it that names the
        /// permission. Both the title and the buttons are in the device's language.
        ///
        /// ```swift
        /// let camera = SystemPrompt.permission(containing: "Access the Camera", pressing: ["Allow"])
        /// ```
        ///
        /// Available on iOS and iPadOS only, where the home screen process owns these alerts.
        /// - Parameters:
        ///   - titleFragment: Part of the alert's title, compared ignoring case.
        ///   - buttonLabels: The labels of the buttons to press, in the order to try them.
        /// - Returns: The prompt.
        @available(macOS, unavailable, message: "Only iOS and iPadOS show permission alerts this way.")
        @available(macCatalyst, unavailable, message: "Only iOS and iPadOS show permission alerts this way.")
        @available(tvOS, unavailable, message: "Only iOS and iPadOS show permission alerts this way.")
        @available(visionOS, unavailable, message: "Only iOS and iPadOS show permission alerts this way.")
        @available(watchOS, unavailable, message: "Only iOS and iPadOS show permission alerts this way.")
        public static func permission(
            containing titleFragment: String, pressing buttonLabels: [String]
        ) -> SystemPrompt {
            SystemPrompt(
                name: "Permission: \(titleFragment)", ownerBundleIdentifier: "com.apple.springboard",
                titles: [.contains(titleFragment, caseInsensitive: true)], buttonLabels: buttonLabels)
        }
    }

    /// Matches a sheet or alert whose label satisfies one of `titles`.
    func promptPredicate(titles: [TextMatch]) -> NSPredicate {
        let titled = NSCompoundPredicate(orPredicateWithSubpredicates: titles.map { $0.predicate(forKey: "label") })
        let kinds = NSPredicate(
            format: "elementType IN %@",
            [XCUIElement.ElementType.sheet.rawValue, XCUIElement.ElementType.alert.rawValue])
        return NSCompoundPredicate(andPredicateWithSubpredicates: [kinds, titled])
    }
#endif
