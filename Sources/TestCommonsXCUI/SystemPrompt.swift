#if canImport(XCTest) && (os(macOS) || os(iOS) || os(tvOS) || os(visionOS))
    import XCTest

    /// A system prompt that can cover the app under test, such as iOS's "Save Password?" sheet
    /// after a credential form submits, and how to answer it harmlessly.
    ///
    /// A prompt is looked for in the app under test, where a remote sheet can surface in its
    /// hierarchy, and in the process that owns it while that process runs. The app under test is
    /// `XCUIApplication()`, which needs the UI test target's Target Application; for an app
    /// launched with `XCUIApplication(bundleIdentifier:)`, name it with ``appearing(in:)``.
    public struct SystemPrompt: Sendable {
        /// A short name for the prompt, used in activity names.
        public let name: String

        /// The bundle identifier of the process that draws the prompt.
        public let ownerBundleIdentifier: String

        let answer: @MainActor (_ host: XCUIApplication) -> Bool
        let app: XCUIApplication?

        /// Describes a prompt answered by pressing one of `buttonLabels`.
        ///
        /// The prompt is a sheet or alert whose own label begins with one of `titlePrefixes`,
        /// compared case-insensitively, so the app's own sheets are not pressed; with no prefixes
        /// nothing matches. Pass only harmless buttons, such as "Not Now", in the order to try them.
        ///
        /// - Parameters:
        ///   - name: A short name for the prompt, used in activity names.
        ///   - ownerBundleIdentifier: The bundle identifier of the process that draws the prompt.
        ///   - titlePrefixes: The beginnings of the prompt's titles, in the device's language.
        ///   - buttonLabels: The labels of the buttons that dismiss the prompt harmlessly.
        ///
        /// Unavailable on tvOS, which has no taps; describe the answer with
        /// ``init(name:ownerBundleIdentifier:answer:)`` there.
        @available(tvOS, unavailable)
        public init(
            name: String, ownerBundleIdentifier: String, titlePrefixes: [String], buttonLabels: [String]
        ) {
            self.init(name: name, ownerBundleIdentifier: ownerBundleIdentifier) { host in
                pressPromptButton(in: host, name: name, titlePrefixes: titlePrefixes, buttonLabels: buttonLabels)
            }
        }

        /// Describes a prompt answered by `answer`.
        ///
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
        ///
        /// - Parameter app: The app the prompt can cover.
        /// - Returns: The same prompt, looked for in `app` and its owner.
        public func appearing(in app: XCUIApplication) -> SystemPrompt {
            SystemPrompt(name: name, ownerBundleIdentifier: ownerBundleIdentifier, answer: answer, app: app)
        }
    }

    extension SystemPrompt {
        /// Apple's prompt to save or update a password, or to sign in to an Apple Account, which
        /// Safari's view service draws over the app after a credential form submits. It is
        /// answered with "Not Now" or the like, never "Save".
        ///
        /// Its titles are English: the prompt follows the device's language, not the app's
        /// `-AppleLanguages`, so run on an English device or describe your own ``SystemPrompt``.
        /// Pass it only to waits right after a credential form submits: an app alert titled like
        /// it, with one of its buttons, would be answered too. Unavailable on tvOS.
        @available(tvOS, unavailable)
        public static let savePassword = SystemPrompt(
            name: "Save Password",
            ownerBundleIdentifier: "com.apple.SafariViewService",
            titlePrefixes: [
                "Save Password", "Save this password", "Would you like to save this password",
                "Update Password", "Update saved password", "Sign in to Apple Account",
            ],
            buttonLabels: ["Not Now", "Cancel", "No Thanks", "Don't Save"])
    }

    /// Where a prompt is looked for.
    enum PromptHost: Equatable {
        case app
        case owner
    }

    /// The hosts to look in for a prompt. The app under test is searched whenever the owner may
    /// have drawn into it; `onlyWhileOwnerRuns`, for a look before the first wait, skips the
    /// prompt entirely while its owner isn't running, since then there is nothing to answer yet
    /// and querying under a prompt can raise an error.
    func promptHosts(ownerRuns: Bool, onlyWhileOwnerRuns: Bool) -> [PromptHost] {
        if onlyWhileOwnerRuns, !ownerRuns { return [] }
        return ownerRuns ? [.app, .owner] : [.app]
    }

    /// Matches a sheet or alert whose label begins with one of `titlePrefixes`, case-insensitively.
    func promptPredicate(titlePrefixes: [String]) -> NSPredicate {
        let titled = NSCompoundPredicate(
            orPredicateWithSubpredicates: titlePrefixes.map { NSPredicate(format: "label BEGINSWITH[c] %@", $0) })
        let kinds = NSPredicate(
            format: "elementType IN %@",
            [XCUIElement.ElementType.sheet.rawValue, XCUIElement.ElementType.alert.rawValue])
        return NSCompoundPredicate(andPredicateWithSubpredicates: [kinds, titled])
    }
#endif
