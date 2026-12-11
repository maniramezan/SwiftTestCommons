import TestCommonsXCUI
import XCTest

final class TextUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testReplacingTextClearsJoinedScriptsAndPlaceholders() {
        let app = launchFixture("text")
        XCTAssertTrue(replaceText(in: app.textFields["name"], with: "Mani", timeout: 10, named: "Name"))
        XCTAssertTrue(replaceText(in: app.textFields["search"], with: "abc", timeout: 10, named: "Search"))
        XCTAssertTrue(replaceText(in: app.textFields["search"], with: "", timeout: 10, named: "Search"))
    }

    @MainActor
    func testTheTextInputIsChosenAmongElementsSharingItsIdentifier() {
        let app = launchFixture("text")
        let query = app.descendants(matching: .any).matching(identifier: "query")
        let field = textInput(in: query, timeout: 10)
        XCTAssertGreaterThan(query.count, 1, "The image shares the field's identifier.")
        XCTAssertEqual(field.elementType, .textField)
        XCTAssertTrue(replaceText(in: field, with: "milk", timeout: 10, named: "Query"))
        XCTAssertEqual(textInput(in: app.textFields.matching(identifier: "name"), timeout: 10).elementType, .textField)
    }
}
