import SwiftTestCommonsXCUI
import XCTest

final class TextUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testReplacingTextClearsJoinedScalarsAndPlaceholders() {
        let app = launchFixture("text")
        let name = app.textFields["name"]
        let search = app.textFields["search"]
        XCTAssertTrue(name.replaceText(with: "Sam", timeout: .seconds(10), named: "Name"))
        XCTAssertTrue(search.replaceText(with: "abc", timeout: .seconds(10), named: "Search"))
        XCTAssertTrue(search.clearText(timeout: .seconds(10), named: "Search"))
        XCTAssertTrue(search.wait(for: .placeholder("Search"), timeout: .seconds(1)))
        XCTAssertTrue(search.waitForValue(.empty(placeholder: "Search"), timeout: .seconds(1), named: "Search"))
    }

    @MainActor
    func testEnteredTextIsAddedAtTheCaret() {
        let app = launchFixture("text")
        let search = app.textFields["search"]
        XCTAssertTrue(search.enterText("ab", timeout: .seconds(10), named: "Search"))
        XCTAssertTrue(search.enterText("cd", in: app, timeout: .seconds(10), named: "Search"))
        XCTAssertTrue(search.waitForValue("abcd", timeout: .seconds(5), named: "Search"))
    }

    @MainActor
    func testASecureFieldIsCheckedByItsLength() {
        let app = launchFixture("text")
        let password = app.secureTextFields["password"]
        XCTAssertTrue(password.replaceSecureText(with: "sample-1", timeout: .seconds(10), named: "Password"))
        XCTAssertTrue(password.replaceSecureText(with: "", timeout: .seconds(10), named: "Password"))
    }

    @MainActor
    func testTheTextInputIsChosenAmongElementsSharingItsIdentifier() {
        let app = launchFixture("text")
        let query = app.descendants(matching: .any).matching(identifier: "query")
        let field = query.textInput(timeout: .seconds(10))
        XCTAssertGreaterThan(query.count, 1, "The image shares the field's identifier.")
        XCTAssertEqual(field.elementType, .textField)
        XCTAssertTrue(field.replaceText(with: "milk", timeout: .seconds(10), named: "Query"))
        let name = app.textFields.matching(identifier: "name").textInput(timeout: .seconds(10))
        XCTAssertEqual(name.elementType, .textField)
    }
}
