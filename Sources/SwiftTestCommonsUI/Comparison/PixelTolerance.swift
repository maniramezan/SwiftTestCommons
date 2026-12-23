#if canImport(SwiftUI)
    /// Decides whether two pixels differ by more than a tolerance in any channel.
    ///
    /// All four channels are checked together: each widens to its own 16-bit lane of one integer,
    /// which keeps comparisons fast in the unoptimized builds that tests normally use.
    struct PixelTolerance {
        private static let laneBias: UInt64 = 0x0200_0200_0200_0200
        /// The bias plus the tolerance in every lane.
        private let allowance: UInt64

        init(_ channelTolerance: UInt8) {
            allowance = Self.laneBias &+ UInt64(channelTolerance) &* 0x0001_0001_0001_0001
        }

        func isExceeded(between first: UInt32, and second: UInt32) -> Bool {
            let lhs = UInt64(first & 0x00FF_00FF) | UInt64((first &>> 8) & 0x00FF_00FF) &<< 32
            let rhs = UInt64(second & 0x00FF_00FF) | UInt64((second &>> 8) & 0x00FF_00FF) &<< 32
            // A lane keeps its bias bit exactly when that channel exceeds the other side's by no
            // more than the tolerance. The bias also stops borrows from crossing lanes.
            let within = (allowance &+ lhs &- rhs) & (allowance &+ rhs &- lhs)
            return within & Self.laneBias != Self.laneBias
        }
    }
#endif
