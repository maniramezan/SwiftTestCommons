#if canImport(SwiftUI)
    import Foundation
    import SwiftUI
    import Testing
    import SwiftTestCommonsUI

    extension RenderingTests {
        @MainActor
        struct ViewRenderingTests {
            @Test(arguments: [1.0, 3.0])
            func `offscreen renders have the scaled pixel size and draw only the content`(scale: CGFloat) throws {
                let size = CGSize(width: 24, height: 16)
                let red = try ViewRendering.renderedFrame(rendering: Color.red, size: size, scale: scale)
                let clear = try ViewRendering.renderedFrame(rendering: Color.clear, size: size, scale: scale)
                #expect(red != clear)
                #expect(red.pixelSize == CGSize(width: 24 * scale, height: 16 * scale))
                #expect(clear.pixelData.allSatisfy { $0 == 0 })
            }

            @Test func `offscreen rendering defaults to one pixel per point`() throws {
                let png = try ViewRendering.pngData(rendering: Text("Ready"), size: CGSize(width: 50, height: 20))
                #expect(pngPixelSize(png) == CGSize(width: 50, height: 20))
            }

            @Test func `fractional sizes round up to whole pixels`() throws {
                let frame = try ViewRendering.renderedFrame(
                    rendering: Color.red, size: CGSize(width: 10.2, height: 4.5), scale: 2)
                #expect(frame.pixelSize == CGSize(width: 21, height: 9))
            }

            @Test func `rendering at a fitting width uses the content's ideal height`() throws {
                let content = Color.red.frame(height: 30)
                let frame = try ViewRendering.renderedFrame(rendering: content, fittingWidth: 50, scale: 2)
                #expect(frame.pixelSize == CGSize(width: 100, height: 60))
                let png = try ViewRendering.pngData(rendering: content, fittingWidth: 50)
                #expect(pngPixelSize(png) == CGSize(width: 50, height: 30))
            }

            @Test func `rendering content without a height at a fitting width throws an invalid size error`() {
                #expect(throws: RenderingError.invalidSize(CGSize(width: 50, height: 0))) {
                    try ViewRendering.renderedFrame(rendering: Color.red.frame(height: 0), fittingWidth: 50)
                }
            }

            #if HOSTING_APPKIT
                @Test func `a caller-owned view renders at each scale and needs time to stabilize`() throws {
                    let hosted = HostedView(Color.blue, size: CGSize(width: 24, height: 24))
                    defer { hosted.close() }
                    let view: RenderableView = hosted.view
                    #expect(try ViewRendering.renderedFrame(of: view).pixelWidth >= 24)
                    #expect(
                        pngPixelSize(try ViewRendering.pngData(of: view, scale: 2)) == CGSize(width: 48, height: 48))
                    let stable = try ViewRendering.waitForStableRender(view, scale: 2, timeout: .seconds(2))
                    #expect(try stable == ViewRendering.renderedFrame(of: view, scale: 2))
                    #expect(
                        try ViewRendering.waitForStableRender(view, scale: 1).pixelSize
                            == CGSize(width: 24, height: 24))
                    #expect(throws: RenderingError.unstable) {
                        try ViewRendering.waitForStableRender(view, timeout: .zero)
                    }
                }

                @Test func `a caller-owned view stabilizes in the suspending wait`() async throws {
                    let hosted = HostedView(Color.blue, size: CGSize(width: 24, height: 24))
                    defer { hosted.close() }
                    let stable = try await ViewRendering.waitForStableRender(hosted.view, scale: 2)
                    #expect(stable.pixelSize == CGSize(width: 48, height: 48))
                }

                @Test func `rendering a view of zero size throws an invalid size error`() {
                    #expect(throws: RenderingError.invalidSize(.zero)) {
                        try ViewRendering.renderedFrame(of: NSView(frame: .zero))
                    }
                    #expect(throws: RenderingError.invalidSize(.zero)) {
                        try ViewRendering.pngData(of: NSView(frame: .zero), scale: 2)
                    }
                }
            #elseif HOSTING_UIKIT
                @Test func `undrawn and zero-size views throw instead of returning blank pixels`() {
                    let hosted = HostedView(Color.blue, size: CGSize(width: 24, height: 24))
                    defer { hosted.close() }
                    #expect(throws: RenderingError.notDrawn) {
                        try ViewRendering.renderedFrame(of: hosted.view, scale: 1)
                    }
                    #expect(throws: RenderingError.invalidSize(.zero)) {
                        try ViewRendering.pngData(of: UIView(frame: .zero))
                    }
                }
            #endif
        }
    }
#endif
