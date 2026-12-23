#if XCUI_AUTOMATION
    import Foundation
    import Testing
    import XCTest

    @testable import SwiftTestCommonsXCUI

    @MainActor
    struct SystemPromptTests {
        private static func element(_ type: XCUIElement.ElementType, label: String) -> NSDictionary {
            ["elementType": type.rawValue, "label": label]
        }

        @Test func `a sheet or alert with a matching title matches`() {
            let predicate = promptPredicate(titles: [.hasPrefix("Save Password", caseInsensitive: true)])
            #expect(predicate.evaluate(with: Self.element(.alert, label: "Save Password?")))
            #expect(predicate.evaluate(with: Self.element(.sheet, label: "save password for example.test?")))
            #expect(!predicate.evaluate(with: Self.element(.button, label: "Save Password")))
            #expect(!predicate.evaluate(with: Self.element(.alert, label: "Discard draft?")))
            #expect(!predicate.evaluate(with: Self.element(.alert, label: "Please Save Password")))
        }

        @Test func `a title that starts with the app's name matches by a part of it`() {
            let predicate = promptPredicate(titles: [.contains("access the camera", caseInsensitive: true)])
            #expect(
                predicate.evaluate(with: Self.element(.alert, label: "“ExampleApp” Would Like to Access the Camera")))
            #expect(
                !predicate.evaluate(
                    with: Self.element(.alert, label: "“ExampleApp” Would Like to Access the Microphone")))
        }

        @Test func `with no titles nothing matches`() {
            #expect(!promptPredicate(titles: []).evaluate(with: Self.element(.alert, label: "Anything")))
            #expect(!promptPredicate(titles: [.hasPrefix("")]).evaluate(with: Self.element(.alert, label: "Anything")))
        }

        @Test func `a prompt keeps its name and owner`() {
            let prompt = SystemPrompt(name: "Fixture", ownerBundleIdentifier: "com.example.owner") { _ in true }
            #expect(prompt.name == "Fixture")
            #expect(prompt.ownerBundleIdentifier == "com.example.owner")
            #expect(prompt.app == nil)
        }

        #if os(iOS) && !targetEnvironment(macCatalyst)
            @Test func `permission alerts belong to the home screen`() {
                let prompt = SystemPrompt.permission(containing: "Camera", pressing: ["Allow"])
                #expect(prompt.ownerBundleIdentifier == "com.apple.springboard")
                #expect(prompt.name == "Permission: Camera")
            }
        #endif
    }
#endif
