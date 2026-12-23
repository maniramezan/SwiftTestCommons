import SwiftTestCommonsXCUI
import XCTest

final class AccessibilityAuditUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testAnIssueFailsOnceUnlessItIsExempt() {
        let app = launchFixture("audit")
        XCTAssertTrue(app.staticTexts["faint"].waitToExist(timeout: .seconds(10)))
        XCTAssertTrue(
            XCTAssertAccessibilityAudit(
                of: app, for: .contrast, exempting: [AccessibilityAuditExemption(.contrast, identifier: "faint")]))
        XCTExpectFailure {
            XCTAssertFalse(XCTAssertAccessibilityAudit(of: app, for: .contrast, named: "Fixture"))
        } issueMatcher: { issue in
            issue.compactDescription.contains("Fixture has 1 accessibility issue")
                && issue.compactDescription.contains("faint")
        }
    }
}
