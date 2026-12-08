#if canImport(XCTest) && (os(macOS) || os(iOS) || os(tvOS) || os(visionOS))
    import TestCommons
    import XCTest

    /// Answers the first of `prompts` that covers the app under test.
    ///
    /// Runs on the main actor. Looks in the app under test and in each prompt's owner while it
    /// runs, once, without waiting. An answer shows in the test's results as an activity with a
    /// screenshot of the prompt. Does not assert.
    ///
    /// - Parameter prompts: The prompts to answer, in the order to look for them.
    /// - Returns: Whether a prompt was answered.
    @MainActor
    @discardableResult
    public func answerSystemPrompts(_ prompts: [SystemPrompt]) -> Bool {
        answerSystemPrompts(prompts, onlyWhileOwnerRuns: false)
    }

    /// Waits until `condition` holds, answering any of `prompts` that covers the app when a look
    /// fails.
    ///
    /// Runs on the main actor. The first look waits at most two seconds. When it fails, a prompt
    /// is answered and `condition` gets the whole `timeout` again; otherwise it gets the rest of
    /// `timeout`, and a failure there answers once more. A look that succeeds returns at once,
    /// without looking for a prompt, so wait for something the prompt would cover, such as a
    /// control becoming hittable, and use ``answerSystemPrompts(_:)`` for an explicit sweep.
    /// `condition` waits for at most the seconds it is given and returns whether it holds; it
    /// must not assert, so do not pass an asserting wait such as
    /// ``waitForExistence(_:timeout:answering:lookFirst:named:file:line:)``. Does not assert.
    ///
    /// - Parameters:
    ///   - prompts: The prompts to answer, in the order to look for them.
    ///   - timeout: The nonnegative wait budget in seconds. It restarts after an answer, so the
    ///     total is at most about twice this plus the time spent answering.
    ///   - lookFirst: Whether to answer a prompt already up before the first look, which is
    ///     skipped while the prompt's owner isn't running. Use it right after a form submits:
    ///     evaluating an element under a prompt can raise an error rather than time out.
    ///   - condition: Waits for at most the given seconds and returns whether it holds.
    /// - Returns: Whether `condition` held.
    @MainActor
    @discardableResult
    public func waitAnsweringSystemPrompts(
        _ prompts: [SystemPrompt], timeout: TimeInterval, lookFirst: Bool = false,
        until condition: @MainActor (_ slice: TimeInterval) -> Bool
    ) -> Bool {
        waitAnswering(
            timeout: timeout, lookFirst: lookFirst,
            answer: { answerSystemPrompts(prompts, onlyWhileOwnerRuns: $0) },
            condition: condition)
    }

    /// The sliced wait behind ``waitAnsweringSystemPrompts(_:timeout:lookFirst:until:)``, with
    /// the answering step injected. `answer(true)` answers only while a prompt's owner runs.
    @MainActor
    func waitAnswering(
        timeout: TimeInterval, lookFirst: Bool,
        answer: @MainActor (_ onlyWhileOwnerRuns: Bool) -> Bool,
        condition: @MainActor (_ slice: TimeInterval) -> Bool
    ) -> Bool {
        let answeredFirst = lookFirst && answer(true)
        let first = answeredFirst ? timeout : min(timeout, 2)
        if condition(first) { return true }
        if answer(false) { return condition(timeout) }
        // A wait of two seconds or less has already had its whole budget.
        guard timeout > first else { return false }
        if condition(timeout - first) { return true }
        return answer(false) && condition(timeout)
    }

    @MainActor
    func answerSystemPrompts(_ prompts: [SystemPrompt], onlyWhileOwnerRuns: Bool) -> Bool {
        for prompt in prompts {
            let owner = XCUIApplication(bundleIdentifier: prompt.ownerBundleIdentifier)
            let ownerRuns = owner.state != .notRunning && owner.state != .unknown
            for host in promptHosts(ownerRuns: ownerRuns, onlyWhileOwnerRuns: onlyWhileOwnerRuns) {
                let application = host == .owner ? owner : (prompt.app ?? XCUIApplication())
                guard application.state != .notRunning, application.state != .unknown else { continue }
                if prompt.answer(application) { return true }
            }
        }
        return false
    }

    /// Presses the first of `buttonLabels` on a sheet or alert in `host` titled with one of
    /// `titlePrefixes`, once more if the prompt stays: a prompt still sliding in can drop a press.
    @available(tvOS, unavailable)
    @MainActor
    func pressPromptButton(
        in host: XCUIApplication, name: String, titlePrefixes: [String], buttonLabels: [String]
    ) -> Bool {
        let prompt = host.descendants(matching: .any)
            .matching(promptPredicate(titlePrefixes: titlePrefixes)).firstMatch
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
                for timeout in [2.0, 3.0] {
                    guard let snapshot = try? button.snapshot() else { return true }
                    // A tap computes a hit point like hittability does, so a snapshot without
                    // geometry skips this attempt instead of recording a failure.
                    if FrameGeometry.isUsable(snapshot.frame) { button.tap() }
                    if prompt.waitForNonExistence(timeout: timeout) { return true }
                }
                return false
            }
        }
        return false
    }
#endif
