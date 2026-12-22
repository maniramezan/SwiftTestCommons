#if XCUI_AUTOMATION
    /// Where a prompt is looked for.
    enum PromptHost: Equatable {
        case app
        case owner

        /// The hosts to look in for a prompt.
        ///
        /// The app under test is searched whenever the owner may have drawn into it.
        /// `onlyWhileOwnerRuns`, for a look before the first wait, skips the prompt entirely while its
        /// owner isn't running, since then there is nothing to answer yet and querying under a prompt
        /// can raise an error.
        static func hosts(ownerRuns: Bool, onlyWhileOwnerRuns: Bool) -> [PromptHost] {
            if onlyWhileOwnerRuns, !ownerRuns { return [] }
            return ownerRuns ? [.app, .owner] : [.app]
        }
    }
#endif
