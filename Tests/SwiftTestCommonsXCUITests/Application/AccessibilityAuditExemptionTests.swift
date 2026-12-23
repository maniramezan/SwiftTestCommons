#if XCUI_AUTOMATION
    import Testing
    import XCTest

    @testable import SwiftTestCommonsXCUI

    struct AccessibilityAuditExemptionTests {
        @Test func anExemptionCoversItsTypesForEveryElement() {
            let exemption = AccessibilityAuditExemption(.contrast)
            #expect(exemption.covers(type: .contrast, identifier: "logo"))
            #expect(exemption.covers(type: .contrast, identifier: nil))
            #expect(!exemption.covers(type: .hitRegion, identifier: "logo"))
        }

        @Test func anIdentifierNarrowsItToOneElement() {
            let exemption = AccessibilityAuditExemption(identifier: "logo")
            #expect(exemption.covers(type: .hitRegion, identifier: "logo"))
            #expect(!exemption.covers(type: .hitRegion, identifier: "title"))
            #expect(!exemption.covers(type: .hitRegion, identifier: nil))
        }
    }
#endif
