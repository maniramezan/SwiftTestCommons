#if canImport(SwiftUI)
    import Testing

    @testable import SwiftTestCommonsUI

    struct PixelToleranceTests {
        @Test func `random pixels are compared like four separate channels at every tolerance`() {
            var seed: UInt32 = 42
            func sample() -> UInt32 {
                seed = seed &* 1664525 &+ 1013904223
                return seed
            }
            for tolerance in UInt8.min...UInt8.max {
                let subject = PixelTolerance(tolerance)
                for _ in 0..<64 {
                    let first = sample()
                    let second = sample()
                    let expected = [0, 8, 16, 24].contains { shift in
                        let lhs = Int((first >> shift) & 255)
                        let rhs = Int((second >> shift) & 255)
                        return abs(lhs - rhs) > Int(tolerance)
                    }
                    #expect(subject.isExceeded(between: first, and: second) == expected)
                }
            }
        }

        @Test(arguments: [0, 8, 16, 24] as [UInt32])
        func `every pair of channel values exceeds the tolerance only by absolute difference`(shift: UInt32) {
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
