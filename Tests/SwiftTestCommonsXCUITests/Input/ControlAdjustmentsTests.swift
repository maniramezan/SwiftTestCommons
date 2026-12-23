#if XCUI_AUTOMATION
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct ControlAdjustmentsTests {
        @Test func `switch values are read as text or numbers`() {
            #expect(switchState(of: "1") == true)
            #expect(switchState(of: "0") == false)
            #expect(switchState(of: 1) == true)
            #expect(switchState(of: 2) == nil)
            #expect(switchState(of: "on") == nil)
            #expect(switchState(of: nil) == nil)
        }
    }
#endif
