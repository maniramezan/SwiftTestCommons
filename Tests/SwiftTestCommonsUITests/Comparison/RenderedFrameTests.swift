#if canImport(SwiftUI)
    import Foundation
    import SwiftUI
    import Testing

    @testable import SwiftTestCommonsUI

    extension RenderingTests {
        @MainActor
        struct RenderedFrameTests {
            /// Two opaque pixels side by side: red, then blue.
            private let redBlue = RenderedFrame(
                pixelData: Data([255, 0, 0, 255, 0, 0, 255, 255]), pixelWidth: 2, pixelHeight: 1)

            @Test func `a frame keeps the size and bytes it was created with`() {
                #expect(redBlue.pixelWidth == 2)
                #expect(redBlue.pixelHeight == 1)
                #expect(redBlue.pixelSize == CGSize(width: 2, height: 1))
                #expect(redBlue.pixelData == Data([255, 0, 0, 255, 0, 0, 255, 255]))
            }

            @Test func `frames are equal only when their size and pixels match`() {
                let bytes = Data(repeating: 255, count: 16)
                let wide = RenderedFrame(pixelData: bytes, pixelWidth: 4, pixelHeight: 1)
                let tall = RenderedFrame(pixelData: bytes, pixelWidth: 1, pixelHeight: 4)
                #expect(wide == RenderedFrame(pixelData: bytes, pixelWidth: 4, pixelHeight: 1))
                #expect(wide != tall)
                #expect(
                    wide != RenderedFrame(pixelData: Data(repeating: 254, count: 16), pixelWidth: 4, pixelHeight: 1))
            }

            @Test func `opaque pixels survive a PNG round trip`() throws {
                let png = try redBlue.pngData()
                #expect(pngPixelSize(png) == CGSize(width: 2, height: 1))
                #expect(try RenderedFrame(imageData: png) == redBlue)
            }

            @Test func `pixel rows run from the top left corner downward`() throws {
                let stack = VStack(spacing: 0) {
                    Color(red: 1, green: 0, blue: 0)
                    Color(red: 0, green: 0, blue: 1)
                }
                let frame = try ViewRendering.renderedFrame(rendering: stack, size: CGSize(width: 2, height: 2))
                #expect(Array(frame.pixelData.prefix(4)) == [255, 0, 0, 255])
                #expect(Array(frame.pixelData.suffix(4)) == [0, 0, 255, 255])
            }

            @Test func `creating a frame from undecodable bytes throws`() {
                #expect(throws: RenderingError.decodingFailed) { try RenderedFrame(imageData: Data([1, 2, 3])) }
                #expect(throws: RenderingError.decodingFailed) { try RenderedFrame(imageData: Data()) }
            }

            @Test func `encoding as an unknown image type throws`() {
                #expect(throws: RenderingError.encodingFailed) { try redBlue.encoded(as: "invalid.image.type") }
            }

            @Test func `filling clears the storage, resizes it when needed, and reports a failed draw`() {
                var storage: RenderedFrame? = redBlue
                #expect(RenderedFrame.fill(&storage, pixelWidth: 2, pixelHeight: 1) { $0.allSatisfy { $0 == 0 } })
                #expect(storage?.pixelData == Data(count: 8))
                #expect(RenderedFrame.fill(&storage, pixelWidth: 1, pixelHeight: 3) { $0.count == 12 })
                #expect(storage?.pixelSize == CGSize(width: 1, height: 3))
                #expect(!RenderedFrame.fill(&storage, pixelWidth: 1, pixelHeight: 3) { _ in false })
            }
        }
    }
#endif
