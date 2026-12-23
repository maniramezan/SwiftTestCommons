#if XCUI_AUTOMATION
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct AccessibilityAuditTests {
        @Test func `an issue names its element when the audit did`() {
            #expect(
                auditIssueDescription("Contrast failed", details: "Too low", identifier: "pay", label: "Pay")
                    == "Contrast failed [identifier \"pay\", label \"Pay\"]: Too low")
            #expect(auditIssueDescription("Clipped", details: "Text", identifier: "", label: nil) == "Clipped: Text")
        }

        @Test func `the failure lists every issue`() {
            #expect(auditFailureMessage(name: "Cart", issues: ["a"]) == "Cart has 1 accessibility issue:\n- a")
            #expect(
                auditFailureMessage(name: "Cart", issues: ["a", "b"]) == "Cart has 2 accessibility issues:\n- a\n- b")
        }
    }
#endif
