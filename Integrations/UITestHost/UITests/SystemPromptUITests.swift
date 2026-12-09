import TestCommonsXCUI
import XCTest

final class SystemPromptUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// The fixture's password-style alert, drawn by the app itself, with an owner that never runs.
    @MainActor
    private func passwordPrompt(in app: XCUIApplication) -> SystemPrompt {
        SystemPrompt(
            name: "Fixture password", ownerBundleIdentifier: "dev.testcommons.no-such-owner",
            titlePrefixes: ["Save Password"], buttonLabels: ["Not Now"]
        )
        .appearing(in: app)
    }

    @MainActor
    func testAWaitAnswersAPromptThatCoversTheNextControl() {
        let app = launchFixture("prompts")
        let signIn = app.buttons["sign-in"]
        XCTAssertTrue(TestCommonsXCUI.waitForHittability(signIn, timeout: 10))
        signIn.tap()
        XCTAssertTrue(TestCommonsXCUI.waitForExistence(app.alerts["Save Password?"], timeout: 5))

        XCTAssertTrue(
            TestCommonsXCUI.waitForHittability(
                app.buttons["continue"], timeout: 5, answering: [passwordPrompt(in: app)]))
        XCTAssertFalse(app.alerts["Save Password?"].exists)
        XCTAssertTrue(TestCommonsXCUI.waitForLabel("Status: not saved", on: app.staticTexts["status"], timeout: 5))
    }

    @MainActor
    func testAnAppAlertWithAnotherTitleIsLeftAlone() {
        let app = launchFixture("prompts")
        let discard = app.buttons["discard"]
        XCTAssertTrue(TestCommonsXCUI.waitForHittability(discard, timeout: 10))
        discard.tap()
        let alert = app.alerts["Discard draft?"]
        XCTAssertTrue(TestCommonsXCUI.waitForExistence(alert, timeout: 5))

        XCTAssertFalse(answerSystemPrompts([passwordPrompt(in: app)]))
        XCTAssertTrue(alert.exists)
        alert.buttons["Cancel"].tap()
        XCTAssertTrue(TestCommonsXCUI.waitForLabel("Status: kept", on: app.staticTexts["status"], timeout: 5))
    }

    @MainActor
    func testLookingFirstWaitsForTheOwnerToRun() {
        let app = launchFixture("prompts")
        let signIn = app.buttons["sign-in"]
        XCTAssertTrue(TestCommonsXCUI.waitForHittability(signIn, timeout: 10))
        signIn.tap()
        let alert = app.alerts["Save Password?"]
        XCTAssertTrue(TestCommonsXCUI.waitForExistence(alert, timeout: 5))

        var promptUpAtFirstLook = false
        let held = waitAnsweringSystemPrompts([passwordPrompt(in: app)], timeout: 5, lookFirst: true) { _ in
            promptUpAtFirstLook = alert.exists
            return true
        }
        XCTAssertTrue(held)
        XCTAssertTrue(promptUpAtFirstLook, "lookFirst answered although the prompt's owner never ran")
        XCTAssertTrue(answerSystemPrompts([passwordPrompt(in: app)]))
    }

    @MainActor
    func testASlicedWaitThatFailsReportsOnceAtTheCaller() {
        let app = launchFixture("prompts")
        XCTAssertTrue(TestCommonsXCUI.waitForExistence(app.buttons["sign-in"], timeout: 10))
        var issues = 0
        _ = XCTExpectFailure {
            TestCommonsXCUI.waitForHittability(
                app.buttons["never"], timeout: 2.5, answering: [passwordPrompt(in: app)], named: "Never")
        } issueMatcher: { issue in
            issues += 1
            return issue.compactDescription.contains("Never did not exist and become hittable")
        }
        XCTAssertEqual(issues, 1)
    }
}
