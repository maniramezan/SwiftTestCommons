#if XCUI_AUTOMATION
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct ElementWaitsTests {
        @Test func `an unmet wait names the element the condition and the timeout`() {
            #expect(
                unmetMessage(name: "Submit", condition: .enabled, timeout: .seconds(2))
                    == "Submit did not satisfy 'is enabled' within 2.0 seconds.")
        }

        @Test func `the reason of the last look follows on its own line`() {
            #expect(
                unmetMessage(name: "Submit", condition: .enabled, timeout: .seconds(2), reason: "It is gone.")
                    == "Submit did not satisfy 'is enabled' within 2.0 seconds.\nIt is gone.")
        }
    }
#endif
