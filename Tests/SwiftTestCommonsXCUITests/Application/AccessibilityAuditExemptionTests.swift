#if XCUI_AUTOMATION
    import Testing
    import XCTest

    @testable import SwiftTestCommonsXCUI

    struct AccessibilityAuditExemptionTests {
        @Test func `an exemption covers its types for every element`() {
            let exemption = AccessibilityAuditExemption(.contrast)
            #expect(exemption.covers(type: .contrast, identifier: "logo"))
            #expect(exemption.covers(type: .contrast, identifier: nil))
            #expect(!exemption.covers(type: .hitRegion, identifier: "logo"))
        }

        @Test func `an identifier narrows an exemption to one element`() {
            let exemption = AccessibilityAuditExemption(identifier: "logo")
            #expect(exemption.covers(type: .hitRegion, identifier: "logo"))
            #expect(!exemption.covers(type: .hitRegion, identifier: "title"))
            #expect(!exemption.covers(type: .hitRegion, identifier: nil))
        }
    }
#endif
