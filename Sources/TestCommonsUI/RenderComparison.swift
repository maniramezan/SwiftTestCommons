#if canImport(SwiftUI)
    import Foundation

    /// Compares rendered images by pixel instead of by encoded bytes.
    ///
    /// Byte equality fails on harmless encoder or antialiasing differences between machines.
    /// These comparisons count the pixels whose channels differ by more than a tolerance.
    /// Compare ``RenderedFrame`` values where you have them; the overloads that take encoded
    /// bytes decode both images first.
    ///
    /// ## Topics
    ///
    /// ### Comparing frames
    /// - ``differingPixelFraction(between:and:channelTolerance:)-(RenderedFrame,_,_)``
    /// - ``matches(_:_:channelTolerance:maximumDifferingFraction:)-(RenderedFrame,_,_,_)``
    ///
    /// ### Comparing encoded images
    /// - ``differingPixelFraction(between:and:channelTolerance:)-(Data,_,_)``
    /// - ``matches(_:_:channelTolerance:maximumDifferingFraction:)-(Data,_,_,_)``
    public enum RenderComparison {
        /// The fraction of pixels that differ between two frames.
        /// - Parameters:
        ///   - first: A rendered frame.
        ///   - second: The frame to compare, at the same pixel size.
        ///   - channelTolerance: The largest per-channel difference that still counts as equal.
        /// - Returns: A value from 0 to 1.
        /// - Throws: ``RenderingError/sizeMismatch(first:second:)`` when the pixel sizes differ.
        public static func differingPixelFraction(
            between first: RenderedFrame, and second: RenderedFrame, channelTolerance: UInt8 = 0
        ) throws(RenderingError) -> Double {
            guard first.pixelSize == second.pixelSize else {
                throw .sizeMismatch(first: first.pixelSize, second: second.pixelSize)
            }
            let tolerance = Int(channelTolerance)
            var differing = 0
            first.pixelData.withUnsafeBytes { lhs in
                second.pixelData.withUnsafeBytes { rhs in
                    var index = 0
                    while index < lhs.count {
                        for channel in 0..<4
                        where abs(Int(lhs[index + channel]) - Int(rhs[index + channel])) > tolerance {
                            differing += 1
                            break
                        }
                        index += 4
                    }
                }
            }
            return Double(differing) / Double(first.pixelWidth * first.pixelHeight)
        }

        /// The fraction of pixels that differ between two encoded images.
        ///
        /// Both images are drawn into premultiplied 8-bit sRGB buffers before comparison, so
        /// different encodings of the same pixels compare equal.
        /// - Parameters:
        ///   - first: PNG or other ImageIO-readable bytes.
        ///   - second: The image to compare, at the same pixel size.
        ///   - channelTolerance: The largest per-channel difference that still counts as equal.
        /// - Returns: A value from 0 to 1.
        /// - Throws: ``RenderingError/decodingFailed`` when either image cannot be decoded, or
        ///   ``RenderingError/sizeMismatch(first:second:)`` when the pixel sizes differ.
        public static func differingPixelFraction(
            between first: Data, and second: Data, channelTolerance: UInt8 = 0
        ) throws(RenderingError) -> Double {
            try differingPixelFraction(
                between: RenderedFrame(imageData: first), and: RenderedFrame(imageData: second),
                channelTolerance: channelTolerance)
        }

        /// Whether two frames match within the given tolerances.
        /// - Parameters:
        ///   - first: A rendered frame.
        ///   - second: The frame to compare, at the same pixel size.
        ///   - channelTolerance: The largest per-channel difference that still counts as equal.
        ///   - maximumDifferingFraction: The largest fraction of differing pixels, from 0 to 1.
        /// - Returns: Whether few enough pixels differ.
        /// - Throws: ``RenderingError/sizeMismatch(first:second:)`` when the pixel sizes differ.
        /// - Precondition: `maximumDifferingFraction` is from 0 to 1.
        public static func matches(
            _ first: RenderedFrame, _ second: RenderedFrame, channelTolerance: UInt8 = 0,
            maximumDifferingFraction: Double = 0
        ) throws(RenderingError) -> Bool {
            precondition(maximumDifferingFraction >= 0 && maximumDifferingFraction <= 1)
            return try differingPixelFraction(between: first, and: second, channelTolerance: channelTolerance)
                <= maximumDifferingFraction
        }

        /// Whether two encoded images match within the given tolerances.
        /// - Parameters:
        ///   - first: PNG or other ImageIO-readable bytes.
        ///   - second: The image to compare, at the same pixel size.
        ///   - channelTolerance: The largest per-channel difference that still counts as equal.
        ///   - maximumDifferingFraction: The largest fraction of differing pixels, from 0 to 1.
        /// - Returns: Whether few enough pixels differ.
        /// - Throws: ``RenderingError/decodingFailed`` when either image cannot be decoded, or
        ///   ``RenderingError/sizeMismatch(first:second:)`` when the pixel sizes differ.
        /// - Precondition: `maximumDifferingFraction` is from 0 to 1.
        public static func matches(
            _ first: Data, _ second: Data, channelTolerance: UInt8 = 0, maximumDifferingFraction: Double = 0
        ) throws(RenderingError) -> Bool {
            try matches(
                RenderedFrame(imageData: first), RenderedFrame(imageData: second),
                channelTolerance: channelTolerance, maximumDifferingFraction: maximumDifferingFraction)
        }
    }
#endif
