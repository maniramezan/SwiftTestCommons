#if XCUI_AUTOMATION
    import Testing
    import XCTest

    @testable import SwiftTestCommonsXCUI

    struct TextInputChoiceTests {
        @Test func aSingleMatchIsTheQuerysOwnElementWithoutCountingInputs() {
            let choice = TextInputChoice(
                matches: 1,
                inputs: {
                    Issue.record("Counted inputs for a single match")
                    return 0
                })
            #expect(choice == .query)
        }

        @Test func noMatchIsTheQuerysOwnElement() {
            #expect(TextInputChoice(matches: 0, inputs: { 1 }) == .query)
        }

        @Test func amongSeveralMatchesTheOneInputIsChosen() {
            #expect(TextInputChoice(matches: 2, inputs: { 1 }) == .input)
        }

        @Test(arguments: [0, 2, 3])
        func anyOtherMultipleMatchStaysAmbiguous(inputs: Int) {
            #expect(TextInputChoice(matches: 3, inputs: { inputs }) == .query)
        }

        @Test func everyTextTakingTypeCounts() {
            #expect(TextInputChoice.elementTypes == [.textField, .secureTextField, .searchField, .textView])
        }
    }
#endif
