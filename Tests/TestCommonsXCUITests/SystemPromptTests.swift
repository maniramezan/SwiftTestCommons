#if canImport(XCTest) && (os(macOS) || os(iOS) || os(tvOS) || os(visionOS))
    import Foundation
    import Testing
    import XCTest

    @testable import TestCommonsXCUI

    struct SystemPromptTests {
        private static func element(_ type: XCUIElement.ElementType, label: String) -> NSDictionary {
            ["elementType": type.rawValue, "label": label]
        }

        @Test func aSheetOrAlertTitledWithAPrefixMatchesCaseInsensitively() {
            let predicate = promptPredicate(titlePrefixes: ["Save Password"])
            #expect(predicate.evaluate(with: Self.element(.alert, label: "Save Password?")))
            #expect(predicate.evaluate(with: Self.element(.sheet, label: "save password for example.test?")))
        }

        @Test func otherElementsAndOtherTitlesNeverMatch() {
            let predicate = promptPredicate(titlePrefixes: ["Save Password"])
            #expect(!predicate.evaluate(with: Self.element(.button, label: "Save Password")))
            #expect(!predicate.evaluate(with: Self.element(.alert, label: "Discard draft?")))
            #expect(!predicate.evaluate(with: Self.element(.alert, label: "Please Save Password")))
        }

        @Test func withNoPrefixesNothingMatches() {
            #expect(!promptPredicate(titlePrefixes: []).evaluate(with: Self.element(.alert, label: "Anything")))
            #expect(!promptPredicate(titlePrefixes: [""]).evaluate(with: Self.element(.alert, label: "Anything")))
        }

        @Test func theAppIsSearchedAndTheOwnerOnlyWhileItRuns() {
            #expect(promptHosts(ownerRuns: true, onlyWhileOwnerRuns: false) == [.app, .owner])
            #expect(promptHosts(ownerRuns: false, onlyWhileOwnerRuns: false) == [.app])
        }

        @Test func aLookBeforeTheFirstWaitIsSkippedWhileTheOwnerIsNotRunning() {
            #expect(promptHosts(ownerRuns: false, onlyWhileOwnerRuns: true).isEmpty)
            #expect(promptHosts(ownerRuns: true, onlyWhileOwnerRuns: true) == [.app, .owner])
        }
    }
#endif
