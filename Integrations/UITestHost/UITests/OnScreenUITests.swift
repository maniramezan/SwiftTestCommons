import SwiftTestCommonsXCUI
import XCTest

final class OnScreenUITests: XCTestCase {
    // continueAfterFailure stays at its default of true: otherwise the first expected failure
    // ends the test, and nothing after it runs.

    /// Expects one wait for `element` to fail with every one of `fragments` in its message.
    @MainActor
    private func assertOffScreen(
        _ element: XCUIElement, in app: XCUIApplication, saying fragments: [String],
        file: StaticString = #filePath, line: UInt = #line
    ) {
        let expected = ["Target did not satisfy 'is on screen' within 0.2 seconds.\n"] + fragments
        let options = XCTExpectedFailure.Options()
        options.issueMatcher = { issue in expected.allSatisfy { issue.compactDescription.contains($0) } }
        XCTExpectFailure("The wait fails, saying \(fragments).", options: options) {
            XCTAssertFalse(
                element.waitToBeOnScreen(
                    in: app, timeout: .milliseconds(200), named: "Target", file: file, line: line),
                file: file, line: line)
        }
    }

    @MainActor
    func testAnElementThatSlidesInIsWaitedFor() {
        let app = launchFixture("on-screen")
        let banner = app.staticTexts["banner"]
        XCTAssertTrue(banner.waitToExist(timeout: .seconds(10)))
        XCTAssertFalse(banner.satisfies(.onScreen(), within: .zero))
        assertOffScreen(banner, in: app, saying: ["lies outside the app's frame", "identifier: 'banner'"])
        app.buttons["show-banner"].tap()
        XCTAssertTrue(banner.waitToBeOnScreen(timeout: .seconds(5), named: "Banner"))
    }

    @MainActor
    func testCoveredElementsAndPlainContainersAreOnScreenWithoutBeingHittable() {
        let app = launchFixture("on-screen")
        let panel = app.otherElements["panel"]
        let covered = app.staticTexts["covered"]
        XCTAssertTrue(panel.waitToBeOnScreen(in: app, timeout: .seconds(10), named: "Panel"))
        XCTAssertTrue(covered.waitToBeOnScreen(in: app, timeout: .seconds(5), named: "Covered"))
        XCTAssertFalse(panel.isSafelyHittable(within: app.frame))
        XCTAssertFalse(covered.isSafelyHittable(within: app.frame))
        XCTAssertTrue(app.satisfies(.onScreen(in: app), within: .zero))
        XCTAssertTrue(app.windows.firstMatch.satisfies(.onScreen(in: app), within: .zero))
    }

    @MainActor
    func testEveryContainerCutsOffWhatLiesOutsideIt() throws {
        let app = launchFixture("on-screen")
        let rows = app.scrollViews["rows"]
        XCTAssertTrue(app.staticTexts["row-0"].waitToBeOnScreen(in: app, timeout: .seconds(10), named: "Row 0"))

        // Row 2 crosses the bottom of the scroll view; row 3 lies below it, inside the screen.
        let partial = try app.staticTexts["row-2"].snapshot().frame
        XCTAssertTrue(partial.minY < rows.frame.maxY && partial.maxY > rows.frame.maxY)
        XCTAssertTrue(app.staticTexts["row-2"].satisfies(.onScreen(in: app), within: .zero))
        XCTAssertTrue(app.frame.contains(try app.staticTexts["row-3"].snapshot().frame))
        assertOffScreen(app.staticTexts["row-3"], in: app, saying: ["is cut off by a container with frame"])

        // The box does not clip, so this text is drawn below it. It is off screen all the same.
        XCTAssertTrue(app.frame.contains(try app.staticTexts["overflowing"].snapshot().frame))
        assertOffScreen(app.staticTexts["overflowing"], in: app, saying: ["is cut off by a container with frame"])

        assertOffScreen(app.staticTexts["row-39"], in: app, saying: ["lies outside the app's frame"])
        XCTAssertTrue(
            rows.scrollToHittable(
                app.staticTexts["row-6"], revealing: .below, maxAttempts: 10, in: app, named: "Row 6"))
        XCTAssertTrue(app.staticTexts["row-6"].waitToBeOnScreen(in: app, timeout: .seconds(5), named: "Row 6"))
        XCTAssertFalse(app.staticTexts["row-0"].satisfies(.onScreen(in: app), within: .zero))
    }

    @MainActor
    func testSeveralMatchesThrowAndEachOneIsToldApartByItsFrame() {
        let app = launchFixture("on-screen")
        let twins = app.staticTexts.matching(identifier: "twin")
        XCTAssertTrue(twins.waitForCount(2, timeout: .seconds(10), named: "Twins"))
        XCTAssertThrowsError(try app.staticTexts["twin"].snapshot())
        assertOffScreen(
            app.staticTexts["twin"], in: app,
            saying: ["Its snapshot could not be read: ", "Multiple matching elements found"])
        let shown = twins.allElementsBoundByIndex.filter { $0.satisfies(.onScreen(in: app), within: .zero) }
        XCTAssertEqual(shown.count, 1)
        XCTAssertEqual(shown.first?.isSafelyHittable(within: app.frame), true)
    }

    @MainActor
    func testMissingAndSizelessElementsAreOffScreen() {
        let app = launchFixture("on-screen")
        XCTAssertTrue(app.staticTexts["row-0"].waitToExist(timeout: .seconds(10)))
        assertOffScreen(
            app.staticTexts["missing"], in: app, saying: ["Its snapshot could not be read: ", "No matches found"])
        assertOffScreen(app.staticTexts["empty"], in: app, saying: ["width: 0.0, height: 0.0) has no area."])
    }

    @MainActor
    func testAnElementBehindASheetIsLeftOutOfTheAppsSnapshot() throws {
        let app = launchFixture("on-screen")
        XCTAssertTrue(app.buttons["show-sheet"].tapWhenHittable(timeout: .seconds(10)))
        XCTAssertTrue(app.staticTexts["sheet"].waitToBeOnScreen(in: app, timeout: .seconds(5), named: "Sheet"))
        XCTAssertNoThrow(try app.staticTexts["row-1"].snapshot())
        assertOffScreen(
            app.staticTexts["row-1"], in: app,
            saying: ["The app's snapshot does not hold it, and it is not hittable."])
        // The sheet has a text that looks like the hidden first row, somewhere else.
        let hidden = app.scrollViews["rows"].staticTexts["row-0"]
        XCTAssertNoThrow(try hidden.snapshot())
        assertOffScreen(hidden, in: app, saying: ["No matching element in the app's snapshot has its frame"])
    }

    @MainActor
    func testAKeyInTheKeyboardsWindowIsOnScreen() {
        let app = launchFixture("sheet-list")
        XCTAssertTrue(app.textFields["amount"].tapWhenHittable(timeout: .seconds(10)))
        XCTAssertTrue(app.waitForKeyboard(timeout: .seconds(5)))
        XCTAssertTrue(app.keyboards.firstMatch.waitToBeOnScreen(in: app, timeout: .seconds(5), named: "Keyboard"))
        XCTAssertTrue(app.keys.firstMatch.waitToBeOnScreen(in: app, timeout: .seconds(5), named: "Key"))
    }

    @MainActor
    func testASystemAlertOutsideTheAppsSnapshotCountsWhileHittable() {
        let app = launchFixture("prompts") { $0.resetPermissions(for: [.contacts]) }
        XCTAssertTrue(app.buttons["contacts"].tapWhenHittable(timeout: .seconds(10)))
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let button = springboard.alerts.buttons.firstMatch
        XCTAssertTrue(button.waitToBeOnScreen(in: app, timeout: .seconds(10), named: "Alert button"))
        XCTAssertTrue(button.waitToBeOnScreen(in: springboard, timeout: .seconds(5), named: "Alert button"))
        XCTAssertTrue(
            app.staticTexts["status"].waitForLabel(
                "Status: contacts denied", timeout: .seconds(10),
                answering: [.permission(containing: "Contacts", pressing: ["Don’t Allow", "Don't Allow"])]))
    }

    @MainActor
    func testAnAppThatIsNotRunningCannotBeRead() {
        let app = launchFixture("on-screen")
        XCTAssertTrue(app.staticTexts["row-0"].waitToExist(timeout: .seconds(10)))
        let other = XCUIApplication(bundleIdentifier: "com.example.no-such-app")
        assertOffScreen(app.staticTexts["row-0"], in: other, saying: ["The app's snapshot could not be read: "])
    }
}
