#if XCUI_AUTOMATION
    import SwiftTestCommons
    import XCTest

    extension XCUIApplication {
        /// Answers the first of `prompts` that covers this app, without waiting or failing the test.
        ///
        /// Looks once in this app and in each prompt's owner while it runs. An answer shows in the
        /// test's results as an activity with a screenshot of the prompt.
        /// - Parameter prompts: The prompts to answer, in the order to look for them.
        /// - Returns: Whether a prompt was answered.
        @discardableResult
        public func answerSystemPrompts(_ prompts: [SystemPrompt]) -> Bool {
            answer(prompts, onlyWhileOwnerRuns: false, defaultApp: self)
        }

        /// Waits until `condition` holds, answering any of `prompts` that covers this app, without
        /// failing the test.
        ///
        /// The element and query waits do this through their `answering:` parameter; use this for any
        /// other condition. `condition` is given one slice of the timeout at a time. After each slice
        /// that fails, the prompts are looked for once. A condition that holds returns at once,
        /// without looking for a prompt, so wait for something a prompt would cover, such as a
        /// control becoming hittable.
        ///
        /// - Parameters:
        ///   - prompts: The prompts to answer, in the order to look for them.
        ///   - timeout: The nonnegative time to wait. The first answer restarts it, so the total is at
        ///     most about twice this plus the time spent answering.
        ///   - probeInterval: The length of a slice, which is how soon a prompt that appears is
        ///     answered. A shorter one looks for prompts more often, and each look costs queries.
        ///   - lookFirst: Whether to answer a prompt already up before the first slice, which is
        ///     skipped while the prompt's owner isn't running. Use it right after a form submits:
        ///     evaluating an element under a prompt can raise an error rather than time out.
        ///   - condition: Waits for at most the duration it is given and returns whether it holds. It
        ///     must not fail the test, so use
        ///     ``XCUIAutomation/XCUIElement/satisfies(_:within:answering:lookFirst:)`` in it.
        /// - Returns: Whether `condition` held in time.
        /// - Precondition: `probeInterval` is positive.
        public func waitAnsweringSystemPrompts(
            _ prompts: [SystemPrompt], timeout: Duration, probeInterval: Duration = .seconds(1),
            lookFirst: Bool = false, until condition: (_ slice: Duration) -> Bool
        ) -> Bool {
            precondition(probeInterval > .zero, "The probe interval must be positive.")
            return waitAnswering(
                prompts, timeout: timeout, probeInterval: probeInterval, lookFirst: lookFirst, defaultApp: self,
                until: condition)
        }
    }

    /// Runs `condition` in slices, answering `prompts` between them. With no prompts, the condition
    /// gets the whole timeout at once.
    @MainActor
    func waitAnswering(
        _ prompts: [SystemPrompt], timeout: Duration, probeInterval: Duration = WaitTuning.promptProbeInterval,
        lookFirst: Bool, defaultApp: XCUIApplication?, until condition: (_ slice: Duration) -> Bool
    ) -> Bool {
        guard !prompts.isEmpty else { return condition(timeout) }
        return waitAnswering(
            timeout: timeout, probeInterval: probeInterval, lookFirst: lookFirst,
            answer: { answer(prompts, onlyWhileOwnerRuns: $0, defaultApp: defaultApp) }, condition: condition)
    }

    /// The sliced wait behind ``waitAnswering(_:timeout:probeInterval:lookFirst:defaultApp:until:)``,
    /// with the clock and the answering step injected.
    ///
    /// `answer(true)` answers only while a prompt's owner runs. The first answer after a failed slice
    /// restarts the timeout; later ones do not, so a prompt that keeps returning cannot hold the wait
    /// up. Time spent looking for a prompt is made up for by one more look when it runs past the
    /// deadline.
    func waitAnswering(
        timeout: Duration, probeInterval: Duration, lookFirst: Bool,
        clock: @escaping () -> ContinuousClock.Instant = { ContinuousClock.now },
        answer: (_ onlyWhileOwnerRuns: Bool) -> Bool, condition: (_ slice: Duration) -> Bool
    ) -> Bool {
        if lookFirst { _ = answer(true) }
        var budget = WaitBudget(timeout, clock: clock)
        var restarted = false
        while true {
            if condition(min(probeInterval, budget.remaining)) { return true }
            let spent = budget.remaining == .zero
            let answered = answer(false)
            if answered, !restarted {
                restarted = true
                budget = WaitBudget(timeout, clock: clock)
            } else if spent {
                return answered && condition(.zero)
            }
        }
    }

    @MainActor
    private func answer(_ prompts: [SystemPrompt], onlyWhileOwnerRuns: Bool, defaultApp: XCUIApplication?) -> Bool {
        for prompt in prompts {
            let owner = XCUIApplication(bundleIdentifier: prompt.ownerBundleIdentifier)
            for host in PromptHost.hosts(ownerRuns: isRunning(owner.state), onlyWhileOwnerRuns: onlyWhileOwnerRuns) {
                let application = host == .owner ? owner : (prompt.app ?? defaultApp ?? XCUIApplication())
                guard isRunning(application.state) else { continue }
                if prompt.answer(application) { return true }
            }
        }
        return false
    }

    /// Whether an application in `state` has a process to query.
    func isRunning(_ state: XCUIApplication.State) -> Bool {
        state != .notRunning && state != .unknown
    }

    /// Presses the first of `buttonLabels` on a sheet or alert in `host` titled as one of `titles`,
    /// once more if the prompt stays: a prompt still sliding in can drop a press.
    @available(tvOS, unavailable)
    @MainActor
    func pressPromptButton(
        in host: XCUIApplication, name: String, titles: [TextMatch], buttonLabels: [String]
    ) -> Bool {
        let prompt = host.descendants(matching: .any).matching(promptPredicate(titles: titles)).firstMatch
        guard prompt.exists else { return false }
        for label in buttonLabels {
            let button = prompt.buttons[label].firstMatch
            guard button.exists else { continue }
            // A snapshot of an element that is gone throws instead of failing the test, so the
            // prompt closing on its own between the look and the press is not a failure.
            let title = (try? prompt.snapshot())?.label ?? name
            return XCTContext.runActivity(named: "Answering \"\(title)\" with \(label)") { activity in
                let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
                screenshot.name = name
                screenshot.lifetime = .keepAlways
                activity.add(screenshot)
                for wait in WaitTuning.promptDismissalWaits {
                    guard let snapshot = try? button.snapshot() else { return true }
                    // A tap computes a hit point like hittability does, so a snapshot without
                    // geometry skips this attempt instead of recording a failure.
                    if FrameGeometry.isUsable(snapshot.frame) { button.tap() }
                    if prompt.satisfies(.absent, within: wait) { return true }
                }
                return false
            }
        }
        return false
    }
#endif
