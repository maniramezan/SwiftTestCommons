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
    /// - ``matches(_:_:channelTolerance:maxDifferingFraction:)-(RenderedFrame,_,_,_)``
    ///
    /// ### Comparing encoded images
    /// - ``differingPixelFraction(between:and:channelTolerance:)-(Data,_,_)``
    /// - ``matches(_:_:channelTolerance:maxDifferingFraction:)-(Data,_,_,_)``
    ///
    /// ### Showing differences
    /// - ``differenceImage(between:and:channelTolerance:)-(RenderedFrame,_,_)``
    /// - ``differenceImage(between:and:channelTolerance:)-(Data,_,_)``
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
            return fraction(differingPixelCount(first, second, channelTolerance: channelTolerance), of: first)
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
            guard try !isSameImage(first, second) else { return 0 }
            return try differingPixelFraction(
                between: RenderedFrame(imageData: first), and: RenderedFrame(imageData: second),
                channelTolerance: channelTolerance)
        }

        /// Whether two frames match within the given tolerances.
        /// - Parameters:
        ///   - first: A rendered frame.
        ///   - second: The frame to compare, at the same pixel size.
        ///   - channelTolerance: The largest per-channel difference that still counts as equal.
        ///   - maxDifferingFraction: The largest fraction of differing pixels, from 0 to 1.
        /// - Returns: Whether few enough pixels differ.
        /// - Throws: ``RenderingError/sizeMismatch(first:second:)`` when the pixel sizes differ.
        /// - Precondition: `maxDifferingFraction` is from 0 to 1.
        public static func matches(
            _ first: RenderedFrame, _ second: RenderedFrame, channelTolerance: UInt8 = 0,
            maxDifferingFraction: Double = 0
        ) throws(RenderingError) -> Bool {
            precondition(
                maxDifferingFraction >= 0 && maxDifferingFraction <= 1, "A differing fraction must be from 0 to 1")
            guard first.pixelSize == second.pixelSize else {
                throw .sizeMismatch(first: first.pixelSize, second: second.pixelSize)
            }
            // One pixel of slack keeps rounding here from deciding the result: a count above this
            // limit is over the fraction, and the comparison below settles every other count.
            let total = Double(first.pixelWidth * first.pixelHeight)
            let limit = Int((maxDifferingFraction * total).rounded(.up)) + 1
            let differing = differingPixelCount(first, second, channelTolerance: channelTolerance, stoppingAbove: limit)
            return fraction(differing, of: first) <= maxDifferingFraction
        }

        /// Whether two encoded images match within the given tolerances.
        /// - Parameters:
        ///   - first: PNG or other ImageIO-readable bytes.
        ///   - second: The image to compare, at the same pixel size.
        ///   - channelTolerance: The largest per-channel difference that still counts as equal.
        ///   - maxDifferingFraction: The largest fraction of differing pixels, from 0 to 1.
        /// - Returns: Whether few enough pixels differ.
        /// - Throws: ``RenderingError/decodingFailed`` when either image cannot be decoded, or
        ///   ``RenderingError/sizeMismatch(first:second:)`` when the pixel sizes differ.
        /// - Precondition: `maxDifferingFraction` is from 0 to 1.
        public static func matches(
            _ first: Data, _ second: Data, channelTolerance: UInt8 = 0, maxDifferingFraction: Double = 0
        ) throws(RenderingError) -> Bool {
            precondition(
                maxDifferingFraction >= 0 && maxDifferingFraction <= 1, "A differing fraction must be from 0 to 1")
            guard try !isSameImage(first, second) else { return true }
            return try matches(
                RenderedFrame(imageData: first), RenderedFrame(imageData: second),
                channelTolerance: channelTolerance, maxDifferingFraction: maxDifferingFraction)
        }

        /// An image that shows where two frames differ, to attach when a comparison fails.
        ///
        /// Differing pixels are opaque red. The rest is a faded grayscale copy of the first frame,
        /// so the position of a difference stays recognizable.
        /// - Parameters:
        ///   - first: A rendered frame.
        ///   - second: The frame to compare, at the same pixel size.
        ///   - channelTolerance: The largest per-channel difference that still counts as equal.
        /// - Returns: An opaque frame of the same pixel size; encode it with ``RenderedFrame/pngData()``.
        /// - Throws: ``RenderingError/sizeMismatch(first:second:)`` when the pixel sizes differ.
        public static func differenceImage(
            between first: RenderedFrame, and second: RenderedFrame, channelTolerance: UInt8 = 0
        ) throws(RenderingError) -> RenderedFrame {
            guard first.pixelSize == second.pixelSize else {
                throw .sizeMismatch(first: first.pixelSize, second: second.pixelSize)
            }
            let tolerance = PixelTolerance(channelTolerance)
            var output = Data(count: first.pixelData.count)
            output.withUnsafeMutableBytes { (output: UnsafeMutableRawBufferPointer) in
                first.pixelData.withUnsafeBytes { lhs in
                    second.pixelData.withUnsafeBytes { rhs in
                        var offset = 0
                        while offset < lhs.count {
                            let isDifferent = tolerance.isExceeded(
                                between: lhs.loadUnaligned(fromByteOffset: offset, as: UInt32.self),
                                and: rhs.loadUnaligned(fromByteOffset: offset, as: UInt32.self))
                            let faded = fadedGray(lhs, at: offset)
                            output[offset] = isDifferent ? 255 : faded
                            output[offset + 1] = isDifferent ? 0 : faded
                            output[offset + 2] = isDifferent ? 0 : faded
                            output[offset + 3] = 255
                            offset += RenderedFrame.bytesPerPixel
                        }
                    }
                }
            }
            return RenderedFrame(pixelData: output, pixelWidth: first.pixelWidth, pixelHeight: first.pixelHeight)
        }

        /// An image that shows where two encoded images differ, to attach when a comparison fails.
        ///
        /// Draws the same picture as
        /// ``differenceImage(between:and:channelTolerance:)-(RenderedFrame,_,_)``.
        /// - Parameters:
        ///   - first: PNG or other ImageIO-readable bytes.
        ///   - second: The image to compare, at the same pixel size.
        ///   - channelTolerance: The largest per-channel difference that still counts as equal.
        /// - Returns: An opaque frame of the same pixel size; encode it with ``RenderedFrame/pngData()``.
        /// - Throws: ``RenderingError/decodingFailed`` when either image cannot be decoded, or
        ///   ``RenderingError/sizeMismatch(first:second:)`` when the pixel sizes differ.
        public static func differenceImage(
            between first: Data, and second: Data, channelTolerance: UInt8 = 0
        ) throws(RenderingError) -> RenderedFrame {
            try differenceImage(
                between: RenderedFrame(imageData: first), and: RenderedFrame(imageData: second),
                channelTolerance: channelTolerance)
        }

        /// Counts differing pixels in frames of equal size, skipping identical rows in bulk.
        ///
        /// Stops after the row in which the count passes `limit`.
        private static func differingPixelCount(
            _ first: RenderedFrame, _ second: RenderedFrame, channelTolerance: UInt8, stoppingAbove limit: Int = .max
        ) -> Int {
            guard first != second else { return 0 }
            let tolerance = PixelTolerance(channelTolerance)
            let bytesPerRow = first.pixelWidth * RenderedFrame.bytesPerPixel
            var differing = 0
            first.pixelData.withUnsafeBytes { lhs in
                second.pixelData.withUnsafeBytes { rhs in
                    guard let lhsStart = lhs.baseAddress, let rhsStart = rhs.baseAddress else { return }
                    var row = 0
                    while row < lhs.count && differing <= limit {
                        let rowEnd = row &+ bytesPerRow
                        if memcmp(lhsStart + row, rhsStart + row, bytesPerRow) != 0 {
                            var offset = row
                            while offset < rowEnd {
                                let left = lhsStart.loadUnaligned(fromByteOffset: offset, as: UInt32.self)
                                let right = rhsStart.loadUnaligned(fromByteOffset: offset, as: UInt32.self)
                                if left != right && tolerance.isExceeded(between: left, and: right) {
                                    differing &+= 1
                                }
                                offset &+= RenderedFrame.bytesPerPixel
                            }
                        }
                        row = rowEnd
                    }
                }
            }
            return differing
        }

        private static func fraction(_ count: Int, of frame: RenderedFrame) -> Double {
            Double(count) / Double(frame.pixelWidth * frame.pixelHeight)
        }

        /// Whether both arguments are the same bytes, which then need no pixel comparison.
        /// - Throws: ``RenderingError/decodingFailed`` when those bytes are not a readable image.
        private static func isSameImage(_ first: Data, _ second: Data) throws(RenderingError) -> Bool {
            guard first == second else { return false }
            guard RenderedFrame.decodedImage(first) != nil else { throw .decodingFailed }
            return true
        }

        /// The pixel's gray level over white, moved most of the way to white.
        private static func fadedGray(_ pixels: UnsafeRawBufferPointer, at offset: Int) -> UInt8 {
            let sum = Int(pixels[offset]) + Int(pixels[offset + 1]) + Int(pixels[offset + 2])
            let gray = min(255, sum / 3 + 255 - Int(pixels[offset + 3]))
            return UInt8(255 - (255 - gray) / 4)
        }
    }
#endif
