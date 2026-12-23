#if XCUI_GESTURES
    import Testing
    import XCTest

    @testable import SwiftTestCommonsXCUI

    struct TextEntryTests {
        @Test(arguments: [
            (value: "", placeholder: nil as String?, expected: 0),
            (value: "abc", placeholder: nil, expected: 3),
            (value: "Search", placeholder: "Search", expected: 0),
            (value: "Search", placeholder: "", expected: 6),
            (value: "e\u{301}", placeholder: nil, expected: 2),
            (value: "a\u{200C}b", placeholder: "Name", expected: 3),
        ])
        func deletionsCoverEveryScalarButSkipPlaceholders(value: String, placeholder: String?, expected: Int) {
            #expect(deletionCount(for: value, placeholder: placeholder) == expected)
        }

        @Test
        func aFieldWithoutAValueReadsAsEmpty() {
            #expect(fieldText(nil).isEmpty)
            #expect(fieldText("milk") == "milk")
        }

        @Test(arguments: [
            (value: nil as String?, placeholder: nil as String?, expected: nil as Int?),
            (value: "•••", placeholder: "Password", expected: 3),
            (value: "Password", placeholder: "Password", expected: 0),
            (value: "", placeholder: "Password", expected: 0),
        ])
        func bulletsAreCountedAndAPlaceholderIsNone(value: String?, placeholder: String?, expected: Int?) {
            #expect(characterCount(of: value, placeholder: placeholder) == expected)
        }

        @Test func deletesAndTextAreTypedTogether() {
            let delete = XCUIKeyboardKey.delete.rawValue
            #expect(replacementKeys(deletions: 2, text: "ab") == delete + delete + "ab")
            #expect(replacementKeys(deletions: 0, text: "").isEmpty)
        }
    }
#endif
