import SwiftTestCommonsXCUI
import XCTest

final class WaitUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testStateWaitsObserveDelayedChanges() {
        let app = launchFixture("states")
        let submit = app.buttons["submit"]
        let status = app.staticTexts["status"]
        let banner = app.staticTexts["banner"]
        XCTAssertTrue(submit.waitToExist(timeout: .seconds(10), named: "Submit"))
        XCTAssertTrue(submit.wait(for: .disabled, timeout: .seconds(1)))
        XCTAssertTrue(banner.satisfies(.exists, within: .zero))
        let before = "0 percent"
        XCTAssertTrue(status.waitForValue(.equals(before), timeout: .seconds(1)))

        app.buttons["start"].tap()
        XCTAssertTrue(submit.waitToBeEnabled(timeout: .seconds(5), named: "Submit"))
        XCTAssertTrue(submit.waitToBeHittable(timeout: .seconds(5), named: "Submit"))
        XCTAssertTrue(submit.isSafelyHittable(within: app.frame))
        XCTAssertTrue(status.waitForLabel("Status: ready", timeout: .seconds(5)))
        XCTAssertTrue(status.waitForLabel(.contains("READY", caseInsensitive: true), timeout: .seconds(5)))
        XCTAssertTrue(status.waitForValue(.differs(from: before), timeout: .seconds(5)))
        XCTAssertTrue(status.waitForValue(.hasPrefix("100"), timeout: .seconds(5)))
        XCTAssertTrue(banner.waitToDisappear(timeout: .seconds(5), named: "Banner"))
        XCTAssertFalse(banner.isSafelyHittable())
    }

    @MainActor
    func testCombinedAndCustomConditions() throws {
        let app = launchFixture("states")
        let submit = app.buttons["submit"]
        XCTAssertTrue(
            submit.wait(
                for: .all([.disabled, .unselected, .elementType(.button), .label("Submit")]), timeout: .seconds(10)))
        XCTAssertTrue(submit.satisfies(.any([.enabled, .hittable, .disabled]), within: .zero))
        XCTAssertTrue(submit.satisfies(.enabled.negated, within: .zero))
        XCTAssertTrue(submit.satisfies(.matching("has a wide frame") { $0.frame.width > 10 }, within: .zero))
        XCTAssertTrue(submit.satisfies(.label(try .regex("Sub.*")), within: .zero))
        let missing = app.buttons["missing"]
        XCTAssertFalse(missing.satisfies(.exists, within: .milliseconds(300)))
        XCTAssertTrue(missing.satisfies(.notHittable, within: .zero))
        XCTAssertFalse(missing.satisfies(.disabled, within: .zero))
    }

    @MainActor
    func testWaitingForAnyOfSeveralElementsReturnsTheOneThatChanged() {
        let app = launchFixture("states")
        let submit = app.buttons["submit"]
        let found = XCUIElement.waitForAny(
            [app.buttons["missing"], submit], toBe: .exists, timeout: .seconds(10), named: "Next screen")
        XCTAssertEqual(found?.identifier, "submit")
        XCTExpectFailure {
            XCTAssertNil(XCUIElement.waitForAny([submit], toBe: .selected, timeout: .milliseconds(300), named: "Tab"))
        } issueMatcher: { issue in
            issue.compactDescription.contains("Tab did not satisfy 'is selected'")
        }
    }

    @MainActor
    func testCountWaitsAcceptNumbersAndRanges() {
        let app = launchFixture("states")
        let items = app.staticTexts.matching(identifier: "item")
        XCTAssertTrue(items.waitForCount(2, timeout: .seconds(10), named: "Items"))
        XCTAssertTrue(app.buttons["add"].tapWhenHittable(timeout: .seconds(5), named: "Add"))
        XCTAssertTrue(items.waitForCount(3, timeout: .seconds(5), named: "Items"))
        XCTAssertTrue(items.waitForCount(in: 1..., timeout: .seconds(5), named: "Items"))
        XCTAssertTrue(items.waitForCount(in: 2...4, timeout: .seconds(5), named: "Items"))
        XCTExpectFailure {
            XCTAssertFalse(items.waitForCount(in: ...2, timeout: .milliseconds(300), named: "Items"))
        } issueMatcher: { issue in
            issue.compactDescription.contains("found 3")
        }
    }

    @MainActor
    func testSelectionWaitsCountTheSelectedElements() {
        let app = launchFixture("selection")
        let options = app.buttons.matching(identifier: "option")
        XCTAssertTrue(options.waitForSelectedCount(2, timeout: .seconds(10), named: "Options"))
        let last = options.element(boundBy: 3)
        XCTAssertTrue(last.tapWhenHittable(timeout: .seconds(5)))
        XCTAssertTrue(last.waitToBeSelected(timeout: .seconds(5), named: "Last option"))
        XCTAssertTrue(options.waitForSelectedCount(3, timeout: .seconds(5), named: "Options"))
        XCTExpectFailure {
            XCTAssertFalse(options.waitForSelectedCount(0, timeout: .milliseconds(300), named: "Options"))
        } issueMatcher: { issue in
            issue.compactDescription.contains("Options: expected 0 selected")
                && issue.compactDescription.contains("found 3 of 4")
        }
        XCTExpectFailure {
            let missing = app.buttons.matching(identifier: "missing")
            XCTAssertFalse(missing.waitForSelectedCount(0, timeout: .milliseconds(300), named: "Missing"))
        } issueMatcher: { issue in
            issue.compactDescription.contains("Missing matched no elements")
        }
    }

    @MainActor
    func testOneHittableElementIsToldFromNoneAndSeveral() {
        let app = launchFixture("states")
        let add = app.buttons.matching(identifier: "add")
        XCTAssertNotNil(add.waitForUniqueHittable(timeout: .seconds(10)))
        guard case .unique = add.hittableMatch() else { return XCTFail("Expected one Add button") }
        let items = app.staticTexts.matching(identifier: "item")
        guard case .ambiguous = items.hittableMatch() else { return XCTFail("Expected several items") }
        let missing = app.buttons.matching(identifier: "missing")
        guard case .none = missing.hittableMatch() else { return XCTFail("Expected no match") }
        XCTExpectFailure {
            XCTAssertNil(items.waitForUniqueHittable(timeout: .milliseconds(300), named: "Items"))
        } issueMatcher: { issue in
            issue.compactDescription.contains("found more than one")
        }
        XCTExpectFailure {
            XCTAssertNil(missing.waitForUniqueHittable(timeout: .milliseconds(300), named: "Missing"))
        } issueMatcher: { issue in
            issue.compactDescription.contains("found none")
        }
    }

    @MainActor
    func testAMovingElementSettles() {
        let app = launchFixture("motion")
        let box = app.staticTexts["box"]
        XCTAssertTrue(app.buttons["slide"].tapWhenHittable(timeout: .seconds(10)))
        XCTAssertTrue(box.waitForStableFrame(timeout: .seconds(10), named: "Box"))
        XCTAssertTrue(app.staticTexts["status"].waitForLabel("Status: moved", timeout: .seconds(5)))
        XCTExpectFailure {
            XCTAssertFalse(app.waitForStableFrame(includingContent: true, timeout: .seconds(2), named: "Screen"))
        } issueMatcher: { issue in
            issue.compactDescription.contains("Screen did not hold a usable frame still")
        }
    }

    @MainActor
    func testTimeoutsRecordOneFailureNamingTheElementAndTheCondition() {
        let app = launchFixture("states")
        let status = app.staticTexts["status"]
        XCTAssertTrue(status.waitToExist(timeout: .seconds(10)))
        XCTExpectFailure {
            XCTAssertFalse(status.waitForLabel("Status: done", timeout: .milliseconds(500), named: "Status"))
        } issueMatcher: { issue in
            issue.compactDescription.contains("Status did not satisfy 'label equals \"Status: done\"'")
        }
        XCTExpectFailure {
            XCTAssertFalse(status.waitToBeFocused(timeout: .milliseconds(300), named: "Status"))
        } issueMatcher: { issue in
            issue.compactDescription.contains("Status did not satisfy 'has focus'")
        }
        XCTExpectFailure {
            XCTAssertFalse(app.buttons["submit"].wait(for: .placeholder("x"), timeout: .zero, named: "Submit"))
        }
        XCTExpectFailure {
            XCTAssertFalse(app.buttons["missing"].tapWhenHittable(timeout: .milliseconds(300), named: "Missing"))
        }
    }
}
