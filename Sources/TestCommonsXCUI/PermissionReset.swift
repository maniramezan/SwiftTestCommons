#if XCUI_AUTOMATION
    import XCTest

    extension XCUIApplication {
        /// Forgets the user's answers for `resources`, so the app's next request shows its prompt again.
        ///
        /// The system can terminate a running app when its permissions change, so call this before
        /// launching. Notification permission is not a protected resource and cannot be reset; use a
        /// fresh simulator for it. Answer the prompts with ``SystemPrompt``.
        ///
        /// Unavailable on watchOS.
        /// - Parameter resources: The protected resources, such as `.camera`.
        @available(watchOS, unavailable, message: "watchOS cannot reset permissions.")
        public func resetPermissions(for resources: [XCUIProtectedResource]) {
            for resource in resources {
                resetAuthorizationStatus(for: resource)
            }
        }
    }
#endif
