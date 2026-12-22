#if canImport(SwiftUI)
    import Testing

    @testable import TestCommonsUI

    struct PixelToleranceTests {
        @Test(arguments: [0, 8, 16, 24] as [UInt32])
        func everyChannelPairFollowsTheAbsoluteDifference(shift: UInt32) {
            for tolerance in [0, 1, 2, 127, 254, 255] as [UInt8] {
                let subject = PixelTolerance(tolerance)
                var mistakes = 0
                for first in UInt32(0)...255 {
                    for second in UInt32(0)...255 {
                        let expected = abs(Int(first) - Int(second)) > Int(tolerance)
                        if subject.isExceeded(between: first << shift, and: second << shift) != expected {
                            mistakes += 1
                        }
                    }
                }
                #expect(mistakes == 0, "tolerance \(tolerance)")
            }
        }
    }
#endif
