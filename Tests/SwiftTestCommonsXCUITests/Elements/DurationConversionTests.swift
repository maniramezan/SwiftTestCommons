#if XCUI_AUTOMATION
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct DurationConversionTests {
        @Test(arguments: [(Duration.seconds(2), 2.0), (.milliseconds(250), 0.25), (.zero, 0)])
        func durationsConvertToSeconds(duration: Duration, seconds: Double) {
            #expect(duration.timeInterval == seconds)
        }
    }
#endif
