#if XCUI_AUTOMATION
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct ControlAdjustmentsTests {
        @Test func switchValuesAreReadAsTextOrNumbers() {
            #expect(switchState(of: "1") == true)
            #expect(switchState(of: "0") == false)
            #expect(switchState(of: 1) == true)
            #expect(switchState(of: 2) == nil)
            #expect(switchState(of: "on") == nil)
            #expect(switchState(of: nil) == nil)
        }
    }
#endif
