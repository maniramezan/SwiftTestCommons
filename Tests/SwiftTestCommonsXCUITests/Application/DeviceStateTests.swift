#if os(iOS)
    import Testing
    import UIKit

    @testable import SwiftTestCommonsXCUI

    struct DeviceStateTests {
        @Test func `an unknown orientation is restored as portrait`() {
            #expect(restorableOrientation(.unknown) == .portrait)
            #expect(restorableOrientation(.landscapeLeft) == .landscapeLeft)
        }
    }
#endif
