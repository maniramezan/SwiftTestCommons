#if os(iOS)
    import Testing
    import UIKit

    @testable import SwiftTestCommonsXCUI

    struct DeviceStateTests {
        @Test func anUnknownOrientationIsRestoredAsPortrait() {
            #expect(restorableOrientation(.unknown) == .portrait)
            #expect(restorableOrientation(.landscapeLeft) == .landscapeLeft)
        }
    }
#endif
