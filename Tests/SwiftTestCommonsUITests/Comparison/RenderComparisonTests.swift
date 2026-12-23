#if canImport(SwiftUI)
    import Foundation
    import SwiftUI
    import Testing
    import SwiftTestCommonsUI

    extension RenderingTests {
        @MainActor
        struct RenderComparisonTests {
            private let size = CGSize(width: 10, height: 10)

            /// The plain definition of the comparison, which the optimized one must reproduce.
            private func referenceFraction(_ first: RenderedFrame, _ second: RenderedFrame, tolerance: UInt8) -> Double
            {
                let lhs = Array(first.pixelData)
                let rhs = Array(second.pixelData)
                let differing = stride(from: 0, to: lhs.count, by: 4).count { pixel in
                    (pixel..<pixel + 4).contains { abs(Int(lhs[$0]) - Int(rhs[$0])) > Int(tolerance) }
                }
                return Double(differing) / Double(lhs.count / 4)
            }

            /// Two noise frames in which about `changed` of the bytes were moved by up to `distance`.
            private func noisePair(
                seed: UInt64, width: Int, height: Int, changed: Double, distance: Int
            ) -> (RenderedFrame, RenderedFrame) {
                var random = SeededRandom(seed: seed)
                let first = (0..<width * height * 4).map { _ in UInt8.random(in: 0...255, using: &random) }
                let second = first.map { byte in
                    guard Double.random(in: 0..<1, using: &random) < changed else { return byte }
                    return UInt8(clamping: Int(byte) + Int.random(in: -distance...distance, using: &random))
                }
                return (
                    RenderedFrame(pixelData: Data(first), pixelWidth: width, pixelHeight: height),
                    RenderedFrame(pixelData: Data(second), pixelWidth: width, pixelHeight: height)
                )
            }

            @Test(arguments: [0, 0.001, 0.05, 1] as [Double], [1, 3, 255])
            func resultsEqualTheReferenceImplementation(changed: Double, distance: Int) throws {
                for (index, dimensions) in [(1, 1), (7, 31), (64, 40)].enumerated() {
                    let (first, second) = noisePair(
                        seed: UInt64(index + 1), width: dimensions.0, height: dimensions.1, changed: changed,
                        distance: distance)
                    for tolerance in [0, 1, 2, 128, 255] as [UInt8] {
                        let expected = referenceFraction(first, second, tolerance: tolerance)
                        #expect(
                            try RenderComparison.differingPixelFraction(
                                between: first, and: second, channelTolerance: tolerance) == expected)
                        // The exact fraction and its neighbors are where an early exit could go wrong.
                        for maximum in [0, expected.nextDown, expected, expected.nextUp, 0.5, 1]
                        where (0...1).contains(maximum) {
                            #expect(
                                try RenderComparison.matches(
                                    first, second, channelTolerance: tolerance, maximumDifferingFraction: maximum)
                                    == (expected <= maximum))
                        }
                    }
                }
            }

            @Test func differenceImagesMarkOnlyTheDifferingPixels() throws {
                let first = RenderedFrame(
                    pixelData: Data([0, 0, 0, 255, 255, 255, 255, 255, 0, 0, 0, 0]), pixelWidth: 3, pixelHeight: 1)
                let second = RenderedFrame(
                    pixelData: Data([2, 0, 0, 255, 0, 255, 255, 255, 0, 0, 0, 0]), pixelWidth: 3, pixelHeight: 1)
                let image = try RenderComparison.differenceImage(between: first, and: second, channelTolerance: 2)
                #expect(image.pixelSize == first.pixelSize)
                #expect(Array(image.pixelData) == [192, 192, 192, 255, 255, 0, 0, 255, 255, 255, 255, 255])
            }

            @Test func differenceImagesAcceptEncodedImages() throws {
                let red = try ViewRendering.renderedFrame(rendering: Color.red, size: size)
                let blue = try ViewRendering.renderedFrame(rendering: Color.blue, size: size)
                let image = try RenderComparison.differenceImage(between: red.pngData(), and: blue.pngData())
                #expect(try image == RenderComparison.differenceImage(between: red, and: blue))
                #expect(Array(image.pixelData.prefix(4)) == [255, 0, 0, 255])
            }

            @Test func identicalPixelsMatchAndDifferentPixelsDoNot() throws {
                let red = try ViewRendering.renderedFrame(rendering: Color.red, size: size)
                let blue = try ViewRendering.renderedFrame(rendering: Color.blue, size: size)
                #expect(try RenderComparison.differingPixelFraction(between: red, and: red) == 0)
                #expect(try RenderComparison.differingPixelFraction(between: red, and: blue) == 1)
                #expect(try RenderComparison.matches(red, red))
                #expect(try !RenderComparison.matches(red, blue))
                #expect(try RenderComparison.matches(red, blue, channelTolerance: 255))
            }

            @Test func partialDifferencesAreMeasured() throws {
                let half = HStack(spacing: 0) {
                    Color.red
                    Color.blue
                }
                let red = try ViewRendering.renderedFrame(rendering: Color.red, size: size)
                let split = try ViewRendering.renderedFrame(rendering: half, size: size)
                #expect(try RenderComparison.differingPixelFraction(between: red, and: split) == 0.5)
                #expect(try RenderComparison.matches(red, split, maximumDifferingFraction: 0.5))
                #expect(try !RenderComparison.matches(red, split, maximumDifferingFraction: 0.49))
            }

            @Test func encodedImagesCompareLikeTheirFrames() throws {
                let red = try ViewRendering.pngData(rendering: Color.red, size: size)
                let blue = try ViewRendering.pngData(rendering: Color.blue, size: size)
                #expect(try RenderComparison.differingPixelFraction(between: red, and: red) == 0)
                #expect(try RenderComparison.differingPixelFraction(between: red, and: blue) == 1)
                #expect(try RenderComparison.matches(red, red))
                #expect(try !RenderComparison.matches(red, blue))
            }

            @Test func mismatchedSizesThrowInsteadOfComparing() throws {
                let small = try ViewRendering.renderedFrame(rendering: Color.red, size: size)
                let large = try ViewRendering.renderedFrame(rendering: Color.red, size: size, scale: 2)
                let mismatch = RenderingError.sizeMismatch(first: small.pixelSize, second: large.pixelSize)
                #expect(throws: mismatch) {
                    try RenderComparison.differingPixelFraction(between: small, and: large)
                }
                #expect(throws: mismatch) { try RenderComparison.matches(small, large) }
                #expect(throws: mismatch) { try RenderComparison.differenceImage(between: small, and: large) }
                #expect(throws: mismatch) { try RenderComparison.matches(small.pngData(), large.pngData()) }
            }

            @Test func undecodableImagesThrowInsteadOfComparing() throws {
                let png = try ViewRendering.pngData(rendering: Color.red, size: size)
                #expect(throws: RenderingError.decodingFailed) {
                    try RenderComparison.differingPixelFraction(between: Data([1, 2, 3]), and: png)
                }
                #expect(throws: RenderingError.decodingFailed) { try RenderComparison.matches(png, Data()) }
                // Equal bytes skip the pixel comparison but must still be an image.
                #expect(throws: RenderingError.decodingFailed) { try RenderComparison.matches(Data(), Data()) }
            }
        }
    }
#endif
