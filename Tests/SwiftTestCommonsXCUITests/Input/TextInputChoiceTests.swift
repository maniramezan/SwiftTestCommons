#if XCUI_AUTOMATION
    import Testing
    import XCTest

    @testable import SwiftTestCommonsXCUI

    struct TextInputChoiceTests {
        @Test func `a single match is the query's own element, without counting inputs`() {
            let choice = TextInputChoice(
                matches: 1,
                inputs: {
                    Issue.record("Counted inputs for a single match")
                    return 0
                })
            #expect(choice == .query)
        }

        @Test func `no match gives the query's own element`() {
            #expect(TextInputChoice(matches: 0, inputs: { 1 }) == .query)
        }

        @Test func `the only text input among several matches is chosen`() {
            #expect(TextInputChoice(matches: 2, inputs: { 1 }) == .input)
        }

        @Test(arguments: [0, 2, 3])
        func `several matches without exactly one text input stay ambiguous`(inputs: Int) {
            #expect(TextInputChoice(matches: 3, inputs: { inputs }) == .query)
        }

        @Test func `every element type that takes text counts as an input`() {
            #expect(TextInputChoice.elementTypes == [.textField, .secureTextField, .searchField, .textView])
        }
    }
#endif
