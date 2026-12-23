#if XCUI_AUTOMATION
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct LaunchArgumentsTests {
        @Test func `key-value pairs replace earlier values and keep other flags`() {
            let arguments = replacingLaunchArguments(
                ["-A", "1", "-Flag", "-B", "2", "-A", "3", "-B"], with: [("-A", "x"), ("-B", "y")])
            #expect(arguments == ["-Flag", "-A", "x", "-B", "y"])
        }
    }
#endif
