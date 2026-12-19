#if canImport(SwiftUI)
    import Foundation
    import SwiftUI
    import Testing
    import TestCommonsUI

    extension RenderingTests {
        @MainActor
        struct RenderComparisonTests {
            private let size = CGSize(width: 10, height: 10)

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
                #expect(throws: mismatch) { try RenderComparison.matches(small.pngData(), large.pngData()) }
            }

            @Test func undecodableImagesThrowInsteadOfComparing() throws {
                let png = try ViewRendering.pngData(rendering: Color.red, size: size)
                #expect(throws: RenderingError.decodingFailed) {
                    try RenderComparison.differingPixelFraction(between: Data([1, 2, 3]), and: png)
                }
                #expect(throws: RenderingError.decodingFailed) { try RenderComparison.matches(png, Data()) }
            }
        }
    }
#endif
