#if canImport(XCTest) && (os(macOS) || os(iOS) || os(visionOS))
    import Testing
    import XCTest

    @testable import TestCommonsXCUI

    struct TextInputTests {
        @Test func aSingleMatchIsTheQuerysOwnElementWithoutCountingInputs() {
            var asked = false
            let choice = textInputChoice(
                matches: 1,
                inputs: {
                    asked = true
                    return 0
                })
            #expect(choice == .query)
            #expect(!asked)
        }

        @Test func noMatchIsTheQuerysOwnElement() {
            #expect(textInputChoice(matches: 0, inputs: { 0 }) == .query)
        }

        @Test func amongSeveralMatchesTheOneInputIsChosen() {
            #expect(textInputChoice(matches: 2, inputs: { 1 }) == .input)
        }

        @Test(arguments: [0, 2, 3])
        func anyOtherMultipleMatchStaysAmbiguous(inputs: Int) {
            #expect(textInputChoice(matches: 3, inputs: { inputs }) == .query)
        }

        @Test func everyTextTakingTypeCounts() {
            #expect(textInputTypes == [.textField, .secureTextField, .searchField, .textView])
        }
    }
#endif
