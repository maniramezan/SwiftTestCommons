#if canImport(XCTest) && (os(macOS) || os(iOS) || os(tvOS) || os(visionOS))
    import XCTest

    /// Waits for a query to match candidates, then for exactly `expected` of them to be selected.
    ///
    /// Runs on the main actor. The wait has two phases that share one `timeout` budget. First the
    /// candidate query must match at least one element, so asserting `expected: 0` cannot pass on a
    /// screen that has not loaded. Then the count of selected candidates must reach `expected`.
    /// Failure records one XCTest assertion that names the phase that did not complete, the counts
    /// found, and the query's debug description.
    ///
    /// Counts are of elements as the accessibility hierarchy reports them. Elements are never merged,
    /// filtered, or de-duplicated, so choose a query that names only the selectable items.
    /// XCUITest reports a selected state for every element, so unlike other platforms there is no
    /// element that cannot answer.
    ///
    /// - Parameters:
    ///   - candidates: The caller's explicitly scoped query for the elements that may be selected.
    ///   - expected: The nonnegative number of candidates that must be selected.
    ///   - name: Optional logical query name included in failure diagnostics.
    ///   - timeout: The nonnegative total wait budget in seconds, shared by both phases.
    ///   - file: The calling test's source file. Leave the default to preserve its location.
    ///   - line: The calling test's source line. Leave the default to preserve its location.
    /// - Returns: `true` when the selected count equals `expected` before the timeout; otherwise `false`.
    @MainActor
    @discardableResult
    public func waitForSelectedCount(
        _ candidates: XCUIElementQuery, expected: Int,
        named name: String = "Elements", timeout: TimeInterval = 5,
        file: StaticString = #filePath, line: UInt = #line
    ) -> Bool {
        precondition(expected >= 0)
        let selected = candidates.matching(SelectedCountOutcome.selectedPredicate)
        let clock = ContinuousClock()
        let start = clock.now
        let hasCandidates = SelectedCountOutcome.nonEmptyPredicate.evaluate(with: candidates)
        if !hasCandidates {
            _ = XCTWaiter.wait(
                for: [XCTNSPredicateExpectation(predicate: SelectedCountOutcome.nonEmptyPredicate, object: candidates)],
                timeout: timeout)
        }
        let elapsed = start.duration(to: clock.now)
        let spent = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
        let remaining = max(0, timeout - spent)
        let countPredicate = ElementCondition.queryCount(expected)
        if !countPredicate.evaluate(with: selected) {
            _ = XCTWaiter.wait(
                for: [XCTNSPredicateExpectation(predicate: countPredicate, object: selected)],
                timeout: remaining)
        }
        let candidateCount = candidates.count
        let outcome = SelectedCountOutcome.evaluate(
            candidateCount: candidateCount, selectedCount: selected.count, expected: expected)
        guard let message = outcome.failureMessage(named: name, candidateCount: candidateCount) else { return true }
        XCTFail("\(message)\n\(selected.debugDescription)", file: file, line: line)
        return false
    }
#endif
