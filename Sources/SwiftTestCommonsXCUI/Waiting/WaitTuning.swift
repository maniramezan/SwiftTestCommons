#if XCUI_AUTOMATION
    /// The fixed timings behind the helpers, in one place.
    ///
    /// None of them is a timeout: every wait takes its budget from the caller. These only decide
    /// how a helper spends that budget.
    enum WaitTuning {
        /// The pause after a wait's first unmet look.
        ///
        /// Each later pause doubles, up to ``pollMaximumInterval``, so a change that lands shortly
        /// after a wait starts is seen within tens of milliseconds, while a long wait settles at
        /// four looks a second.
        static let pollInitialInterval: Duration = .milliseconds(50)

        /// The longest pause between two looks of a wait.
        static let pollMaximumInterval: Duration = .milliseconds(250)

        /// The longest a text entry waits, after tapping a field, for the software keyboard or
        /// focus before typing.
        ///
        /// The wait is a courtesy, not a requirement: a simulator with a hardware keyboard
        /// connected shows no software keyboard, so typing goes ahead when the wait runs out.
        static let focusWait: Duration = .seconds(1)

        /// How often a wait that answers system prompts looks for one.
        static let promptProbeInterval: Duration = .seconds(1)

        /// How long a system prompt gets to close after each press of its button.
        ///
        /// A prompt that is still sliding in can drop the first press, so the button is pressed
        /// once per entry: the second press gets a longer wait.
        static let promptDismissalWaits: [Duration] = [.seconds(2), .seconds(3)]

        /// How long a control gets to report a new value after one attempt to change it.
        static let controlSettleWait: Duration = .seconds(1)
    }
#endif
