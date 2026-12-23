#if XCUI_AUTOMATION
    import Foundation
    import Testing
    import XCTest

    @testable import SwiftTestCommonsXCUI

    @MainActor
    struct ElementConditionTests {
        private let missing = ElementLook(nil)

        @Test func `existence and absence are opposites`() {
            let present = ElementLook(FakeSnapshot())
            #expect(ElementCondition.exists.holds(present))
            #expect(!ElementCondition.absent.holds(present))
            #expect(!ElementCondition.exists.holds(missing))
            #expect(ElementCondition.absent.holds(missing))
        }

        @Test(arguments: [true, false])
        func `states and their opposites read the attribute`(state: Bool) {
            let look = ElementLook(
                FakeSnapshot {
                    $0.isEnabled = state
                    $0.isSelected = state
                    $0.hasFocus = state
                }, isHittable: state)
            #expect(ElementCondition.enabled.holds(look) == state)
            #expect(ElementCondition.disabled.holds(look) == !state)
            #expect(ElementCondition.selected.holds(look) == state)
            #expect(ElementCondition.unselected.holds(look) == !state)
            #expect(ElementCondition.focused.holds(look) == state)
            #expect(ElementCondition.unfocused.holds(look) == !state)
            #expect(ElementCondition.hittable.holds(look) == state)
            #expect(ElementCondition.notHittable.holds(look) == !state)
        }

        @Test func `a missing element meets only not hittable and negated conditions`() {
            let states: [ElementCondition] = [
                .enabled, .disabled, .hittable, .selected, .unselected, .focused, .unfocused,
                .label(.differs(from: "x")),
                .value(.empty()), .title(""), .placeholder(""), .elementType(.button),
                .matching("is anything") { _ in true },
            ]
            for state in states {
                #expect(!state.holds(missing), "\(state)")
                #expect(state.negated.holds(missing), "\(state)")
            }
            #expect(ElementCondition.notHittable.holds(missing))
        }

        @Test func `text conditions read their own attribute`() {
            let look = ElementLook(
                FakeSnapshot {
                    $0.label = "Label"
                    $0.value = "Value"
                    $0.title = "Title"
                    $0.placeholderValue = "Placeholder"
                })
            #expect(ElementCondition.label("Label").holds(look))
            #expect(ElementCondition.value("Value").holds(look))
            #expect(ElementCondition.title("Title").holds(look))
            #expect(ElementCondition.placeholder("Placeholder").holds(look))
            #expect(!ElementCondition.label("Value").holds(look))
        }

        @Test(arguments: [
            XCUIElement.ElementType.textField, .secureTextField, .searchField, .textView,
        ])
        func `a text input without a value reads as empty`(type: XCUIElement.ElementType) {
            let field = FakeSnapshot { $0.elementType = type }
            #expect(ElementCondition.value(.empty(placeholder: "Search")).holds(ElementLook(field)))
            #expect(ElementCondition.value(.differs(from: "abc")).holds(ElementLook(field)))
        }

        @Test func `values are compared as text`() {
            #expect(ElementCondition.value("1").holds(ElementLook(FakeSnapshot { $0.value = 1 })))
            #expect(ElementCondition.value("0.5").holds(ElementLook(FakeSnapshot { $0.value = 0.5 })))
            #expect(!ElementCondition.value(.empty()).holds(ElementLook(FakeSnapshot())))
            #expect(textValue(["a"]) == nil)
        }

        @Test func `element types and custom predicates read the snapshot`() {
            let look = ElementLook(
                FakeSnapshot {
                    $0.elementType = .slider
                    $0.children = [FakeSnapshot(), FakeSnapshot()]
                })
            #expect(ElementCondition.elementType(.slider).holds(look))
            #expect(!ElementCondition.elementType(.button).holds(look))
            let twoChildren = ElementCondition.matching("has two children") { $0.children.count == 2 }
            #expect(twoChildren.holds(look))
            #expect(twoChildren.description == "has two children")
        }

        @Test func `combinations follow their parts`() {
            let look = ElementLook(FakeSnapshot { $0.isSelected = true })
            #expect(ElementCondition.all([.enabled, .selected]).holds(look))
            #expect(!ElementCondition.all([.enabled, .unselected]).holds(look))
            #expect(ElementCondition.any([.disabled, .selected]).holds(look))
            #expect(!ElementCondition.any([.disabled, .unselected]).holds(look))
            #expect(ElementCondition.all([]).holds(look))
            #expect(!ElementCondition.any([]).holds(look))
            #expect(!ElementCondition.selected.negated.holds(look))
        }

        @Test(arguments: [
            (ElementCondition.exists, "exists"),
            (.label("Done"), "label equals \"Done\""),
            (.enabled.negated, "not (is enabled)"),
            (.all([.enabled]), "is enabled"),
            (.all([.enabled, .hittable]), "(is enabled) and (is hittable)"),
            (.any([.selected, .focused]), "(is selected) or (has focus)"),
            (.all([]), "is anything"),
            (.any([]), "is nothing"),
        ])
        func `descriptions name the condition`(condition: ElementCondition, description: String) {
            #expect(condition.description == description)
        }

        @Test(arguments: [true, false])
        func `the selection predicate matches selected elements`(selected: Bool) {
            #expect(
                ElementCondition.selectedPredicate.evaluate(with: ["isSelected": selected] as NSDictionary) == selected)
        }
    }
#endif
