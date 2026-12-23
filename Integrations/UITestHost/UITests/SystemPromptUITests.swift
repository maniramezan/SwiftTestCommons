import SwiftTestCommonsXCUI
import XCTest

final class SystemPromptUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    /// The fixture's password-style alert, drawn by the app itself, with an owner that never runs.
    @MainActor
    private func passwordPrompt(in app: XCUIApplication) -> SystemPrompt {
        SystemPrompt(
            name: "Fixture password", ownerBundleIdentifier: "com.example.no-such-owner",
            titles: [.hasPrefix("Save Password")], buttonLabels: ["Not Now"]
        )
        .appearing(in: app)
    }

    @MainActor
    func testAWaitAnswersAPromptThatCoversTheNextControl() {
        let app = launchFixture("prompts")
        let signIn = app.buttons["sign-in"]
        XCTAssertTrue(signIn.waitToBeHittable(timeout: .seconds(10)))
        signIn.tap()
        XCTAssertTrue(app.alerts["Save Password?"].waitToExist(timeout: .seconds(5)))

        XCTAssertTrue(
            app.buttons["continue"].waitToBeHittable(timeout: .seconds(5), answering: [passwordPrompt(in: app)]))
        XCTAssertFalse(app.alerts["Save Password?"].exists)
        XCTAssertTrue(app.staticTexts["status"].waitForLabel("Status: not saved", timeout: .seconds(5)))
    }

    @MainActor
    func testAnAppAlertWithAnotherTitleIsLeftAlone() {
        let app = launchFixture("prompts")
        let discard = app.buttons["discard"]
        XCTAssertTrue(discard.waitToBeHittable(timeout: .seconds(10)))
        discard.tap()
        let alert = app.alerts["Discard draft?"]
        XCTAssertTrue(alert.waitToExist(timeout: .seconds(5)))

        XCTAssertFalse(app.answerSystemPrompts([passwordPrompt(in: app)]))
        XCTAssertTrue(alert.exists)
        alert.buttons["Cancel"].tap()
        XCTAssertTrue(app.staticTexts["status"].waitForLabel("Status: kept", timeout: .seconds(5)))
    }

    @MainActor
    func testLookingFirstWaitsForTheOwnerToRun() {
        let app = launchFixture("prompts")
        let signIn = app.buttons["sign-in"]
        XCTAssertTrue(signIn.waitToBeHittable(timeout: .seconds(10)))
        signIn.tap()
        let alert = app.alerts["Save Password?"]
        XCTAssertTrue(alert.waitToExist(timeout: .seconds(5)))

        var promptUpAtFirstLook = false
        let held = app.waitAnsweringSystemPrompts(
            [passwordPrompt(in: app)], timeout: .seconds(5), lookFirst: true
        ) { _ in
            promptUpAtFirstLook = alert.exists
            return true
        }
        XCTAssertTrue(held)
        XCTAssertTrue(promptUpAtFirstLook, "lookFirst answered although the prompt's owner never ran")
        XCTAssertTrue(app.answerSystemPrompts([passwordPrompt(in: app)]))
    }

    @MainActor
    func testASlicedWaitThatFailsReportsOnceAtTheCaller() {
        let app = launchFixture("prompts")
        XCTAssertTrue(app.buttons["sign-in"].waitToExist(timeout: .seconds(10)))
        var issues = 0
        _ = XCTExpectFailure {
            app.buttons["never"].waitToBeHittable(
                timeout: .milliseconds(2500), answering: [passwordPrompt(in: app)], named: "Never")
        } issueMatcher: { issue in
            issues += 1
            return issue.compactDescription.contains("Never did not satisfy 'is hittable'")
        }
        XCTAssertEqual(issues, 1)
    }

    @MainActor
    func testTheKnownPasswordPromptIsRecognizedByItsTitleAndButton() {
        let app = launchFixture("prompts")
        XCTAssertTrue(app.buttons["sign-in"].tapWhenHittable(timeout: .seconds(10)))
        XCTAssertTrue(app.alerts["Save Password?"].waitToExist(timeout: .seconds(5)))
        XCTAssertTrue(
            app.buttons["continue"].waitToBeHittable(
                timeout: .seconds(5), answering: [.savePassword.appearing(in: app)]))
        XCTAssertTrue(app.staticTexts["status"].waitForLabel("Status: not saved", timeout: .seconds(5)))
    }

    @MainActor
    func testAPermissionAlertIsAnswered() {
        let app = XCUIApplication()
        app.resetPermissions(for: [.contacts])
        app.launchArguments = ["-FixtureScreen", "prompts"]
        app.launch()
        XCTAssertTrue(app.buttons["contacts"].tapWhenHittable(timeout: .seconds(10)))
        XCTAssertTrue(
            app.staticTexts["status"].waitForLabel(
                "Status: contacts denied", timeout: .seconds(10),
                answering: [.permission(containing: "Contacts", pressing: ["Don’t Allow", "Don't Allow"])]))
    }
}
