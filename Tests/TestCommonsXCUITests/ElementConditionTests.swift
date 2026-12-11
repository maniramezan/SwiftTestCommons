#if os(macOS) || os(iOS) || os(tvOS) || os(visionOS)
    import Foundation
    import Testing

    @testable import TestCommonsXCUI

    struct ElementConditionTests {
        @Test(arguments: [true, false])
        func existenceIsExists(exists: Bool) {
            let attributes: NSDictionary = ["exists": exists]
            #expect(ElementCondition.exists.predicate.evaluate(with: attributes) == exists)
        }

        @Test(arguments: [true, false])
        func absenceIsNonExistence(exists: Bool) {
            let attributes: NSDictionary = ["exists": exists]
            #expect(ElementCondition.absent.predicate.evaluate(with: attributes) == !exists)
        }

        @Test(arguments: [
            CGRect?.none, .zero, CGRect(x: 10, y: 10, width: 0, height: 44), .infinite, .null,
            CGRect(x: CGFloat.nan, y: 0, width: 80, height: 44),
        ])
        func hittabilityIsNotAskedWithoutAUsableFrame(frame: CGRect?) {
            var asked = false
            let hittable = ElementCondition.isHittable(frame: frame) {
                asked = true
                return true
            }
            #expect(!hittable)
            #expect(!asked)
        }

        @Test(arguments: [true, false])
        func hittabilityIsAskedForAUsableFrame(hittable: Bool) {
            var asked = false
            let result = ElementCondition.isHittable(frame: CGRect(x: 0, y: 0, width: 80, height: 44)) {
                asked = true
                return hittable
            }
            #expect(result == hittable)
            #expect(asked)
        }

        @Test func theHittablePredicateRejectsAnythingButAnElement() {
            let attributes: NSDictionary = ["exists": true, "isHittable": true]
            #expect(!ElementCondition.hittable.predicate.evaluate(with: attributes))
        }

        @Test func labelsAreLiteralAndRequireExistence() {
            let label = "Ready %@ 'status'"
            let attributes: NSDictionary = ["exists": true, "label": label]
            #expect(ElementCondition.label(label).predicate.evaluate(with: attributes))
            #expect(ElementCondition.labelContaining("%@").predicate.evaluate(with: attributes))
            #expect(!ElementCondition.label("ready %@ 'status'").predicate.evaluate(with: attributes))
            #expect(!ElementCondition.label(label).predicate.evaluate(with: ["exists": false, "label": label]))
        }

        @Test(arguments: [true, false], [true, false])
        func enabledRequiresExistenceAndReadiness(exists: Bool, enabled: Bool) {
            let attributes: NSDictionary = ["exists": exists, "isEnabled": enabled]
            #expect(ElementCondition.enabled.predicate.evaluate(with: attributes) == (exists && enabled))
        }

        @Test(arguments: [true, false])
        func matchingValuesRequireExistence(exists: Bool) {
            let attributes: NSDictionary = ["exists": exists, "value": "ready"]
            #expect(ElementCondition.value("ready").predicate.evaluate(with: attributes) == exists)
            #expect(ElementCondition.valueContaining("ead").predicate.evaluate(with: attributes) == exists)
            #expect(ElementCondition.value("ead").predicate.evaluate(with: attributes) == false)
            #expect(ElementCondition.valueContaining("READY").predicate.evaluate(with: attributes) == false)
        }

        @Test
        func specialCharactersAreLiteralPredicateArguments() {
            let text = "it's 100% %@ ready"
            let attributes: NSDictionary = ["exists": true, "value": text]
            #expect(ElementCondition.value(text).predicate.evaluate(with: attributes))
            #expect(ElementCondition.valueContaining("100% %@").predicate.evaluate(with: attributes))
        }

        @Test(arguments: [
            (ElementCondition.exists, "exist"),
            (.enabled, "exist and become enabled"),
            (.hittable, "exist and become hittable"),
            (.selected, "exist and become selected"),
            (.focused, "exist and gain focus"),
            (.absent, "disappear"),
            (.label("Done"), "exist with label equal to 'Done'"),
            (.labelContaining("Do"), "exist with label containing 'Do'"),
            (.value("1"), "exist with value equal to '1'"),
            (.valueContaining("1"), "exist with value containing '1'"),
            (.emptyValue(placeholder: nil), "exist with an empty value"),
        ])
        func failureDescriptionsNameTheCondition(condition: ElementCondition, description: String) {
            #expect(condition.description == description)
        }

        @Test(arguments: [true, false], [true, false])
        func selectionAndFocusRequireExistence(exists: Bool, state: Bool) {
            let attributes: NSDictionary = ["exists": exists, "isSelected": state, "hasFocus": state]
            #expect(ElementCondition.selected.predicate.evaluate(with: attributes) == (exists && state))
            #expect(ElementCondition.focused.predicate.evaluate(with: attributes) == (exists && state))
        }

        @Test(arguments: [
            (value: "", placeholder: nil as String?, matches: true),
            (value: "Search", placeholder: "Search", matches: true),
            (value: "Search", placeholder: nil, matches: false),
            (value: "abc", placeholder: "Search", matches: false),
        ])
        func emptyValuesAcceptThePlaceholder(value: String, placeholder: String?, matches: Bool) {
            let attributes: NSDictionary = ["exists": true, "value": value]
            #expect(
                ElementCondition.emptyValue(placeholder: placeholder).predicate.evaluate(with: attributes) == matches)
        }

        @Test
        func queryCountsMatchExactly() {
            #expect(ElementCondition.queryCount(3).evaluate(with: ["count": 3] as NSDictionary))
            #expect(!ElementCondition.queryCount(3).evaluate(with: ["count": 4] as NSDictionary))
        }

        @Test
        func missingValuesDoNotMatch() {
            let attributes: NSDictionary = ["exists": true, "value": NSNull()]
            #expect(ElementCondition.value("").predicate.evaluate(with: attributes) == false)
            #expect(ElementCondition.valueContaining("ready").predicate.evaluate(with: attributes) == false)
        }
    }

#endif
