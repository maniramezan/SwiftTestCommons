#if XCUI_AUTOMATION
    import Foundation
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct TextMatchTests {
        @Test(arguments: [
            (TextMatch.equals("Ready"), "Ready", true),
            (.equals("Ready"), "ready", false),
            (.equals("Ready", caseInsensitive: true), "rEADY", true),
            (.contains("ead"), "Ready", true),
            (.contains("EAD"), "Ready", false),
            (.contains("EAD", caseInsensitive: true), "Ready", true),
            (.contains(""), "Ready", false),
            (.hasPrefix("Re"), "Ready", true),
            (.hasPrefix("re"), "Ready", false),
            (.hasPrefix("re", caseInsensitive: true), "Ready", true),
            (.hasPrefix(""), "Ready", false),
            (.hasSuffix("dy"), "Ready", true),
            (.hasSuffix("DY", caseInsensitive: true), "Ready", true),
            (.hasSuffix("Re"), "Ready", false),
            (.differs(from: "Ready"), "Ready", false),
            (.differs(from: "Ready"), "Done", true),
            (.empty(), "", true),
            (.empty(), "Search", false),
            (.empty(placeholder: "Search"), "Search", true),
            (.empty(placeholder: "Search"), "", true),
            (.empty(placeholder: "Search"), "milk", false),
        ])
        func `comparisons`(match: TextMatch, text: String, expected: Bool) {
            #expect(match.matches(text) == expected, "\(match) on \(text)")
        }

        @Test func `missing text never matches`() {
            for match: TextMatch in ["", .differs(from: "x"), .empty(), .contains("a")] {
                #expect(!match.matches(nil))
            }
        }

        @Test func `special characters in text are literal in predicates`() {
            let text = "it's 100% %@ \\ 'ready'"
            #expect(TextMatch.equals(text).matches(text))
            #expect(TextMatch.contains("100% %@").matches(text))
        }

        @Test func `literals and interpolations are exact matches`() {
            let count = 3
            let match: TextMatch = "Items: \(count)"
            #expect(match == .equals("Items: 3"))
        }

        @Test func `patterns match the whole text`() throws {
            let pattern = try TextMatch.regex("[0-9]+ items")
            #expect(pattern.matches("12 items"))
            #expect(!pattern.matches("12 items left"))
            #expect(!pattern.matches("12 ITEMS"))
            #expect(try TextMatch.regex("[0-9]+ items", caseInsensitive: true).matches("12 ITEMS"))
        }

        @Test func `a broken pattern throws instead of crashing at the first look`() {
            let error = #expect(throws: TextMatch.InvalidPattern.self) { try TextMatch.regex("([") }
            #expect(error?.pattern == "([")
            #expect(error?.reason.isEmpty == false)
        }

        @Test func `a query predicate reads the named key`() {
            let attributes: NSDictionary = ["label": "Ready", "title": "Other"]
            #expect(TextMatch.equals("Ready").predicate(forKey: "label").evaluate(with: attributes))
            #expect(!TextMatch.equals("Ready").predicate(forKey: "title").evaluate(with: attributes))
        }

        @Test(arguments: [
            (TextMatch.equals("a"), "equals \"a\""),
            (.contains("a", caseInsensitive: true), "contains \"a\" (ignoring case)"),
            (.hasPrefix("a"), "begins with \"a\""),
            (.hasSuffix("a"), "ends with \"a\""),
            (.differs(from: "a"), "differs from \"a\""),
            (.empty(), "is empty"),
            (.empty(placeholder: "a"), "is empty or \"a\""),
        ])
        func `descriptions name the comparison`(match: TextMatch, description: String) {
            #expect(match.description == description)
        }

        @Test func `pattern descriptions show the pattern`() throws {
            #expect(try TextMatch.regex("a+").description == "matches /a+/")
        }
    }
#endif
