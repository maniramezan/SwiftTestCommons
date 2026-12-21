#if XCUI_AUTOMATION
    import XCTest

    /// Audits the accessibility of the app's current screen, failing the test once with every issue
    /// found.
    ///
    /// XCTest's own audit records one failure for each issue. This collects them all, so a screen with
    /// several is read in one place, and attaches a screenshot of the app to a failure.
    ///
    /// - Parameters:
    ///   - app: The running app to audit.
    ///   - types: The kinds of issue to look for.
    ///   - exemptions: Known issues to leave out.
    ///   - name: A name for the screen, used in the failure message.
    ///   - file: The file to report a failure in. Defaults to the caller's.
    ///   - line: The line to report a failure at. Defaults to the caller's.
    /// - Returns: Whether the audit ran and found nothing. A false result has already failed the test.
    @MainActor
    @discardableResult
    public func XCTAssertAccessibilityAudit(
        of app: XCUIApplication, for types: XCUIAccessibilityAuditType = .all,
        exempting exemptions: [AccessibilityAuditExemption] = [],
        named name: String = "Screen", file: StaticString = #filePath, line: UInt = #line
    ) -> Bool {
        var issues: [String] = []
        do {
            try app.performAccessibilityAudit(for: types) { issue in
                // The issue's element may be gone by now, and a snapshot throws then instead of
                // failing the test.
                let element = try? issue.element?.snapshot()
                let identifier = element?.identifier
                if !exemptions.contains(where: { $0.covers(type: issue.auditType, identifier: identifier) }) {
                    issues.append(
                        auditIssueDescription(
                            issue.compactDescription, details: issue.detailedDescription, identifier: identifier,
                            label: element?.label))
                }
                // Returning true keeps XCTest from recording its own failure for the issue.
                return true
            }
        } catch {
            XCTFail("\(name): the accessibility audit could not run: \(error)", file: file, line: line)
            return false
        }
        guard !issues.isEmpty else { return true }
        app.attachScreenshot(named: "\(name) accessibility audit")
        XCTFail(auditFailureMessage(name: name, issues: issues), file: file, line: line)
        return false
    }

    /// One issue as a line of the failure message, naming the element when the audit did.
    func auditIssueDescription(_ summary: String, details: String, identifier: String?, label: String?) -> String {
        var names: [String] = []
        if let identifier, !identifier.isEmpty { names.append("identifier \"\(identifier)\"") }
        if let label, !label.isEmpty { names.append("label \"\(label)\"") }
        let element = names.isEmpty ? "" : " [\(names.joined(separator: ", "))]"
        return "\(summary)\(element): \(details)"
    }

    /// The failure message listing every issue.
    func auditFailureMessage(name: String, issues: [String]) -> String {
        let count = issues.count == 1 ? "1 accessibility issue" : "\(issues.count) accessibility issues"
        return "\(name) has \(count):\n" + issues.map { "- \($0)" }.joined(separator: "\n")
    }
#endif
