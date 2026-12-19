#if HOSTING
    import Foundation
    import SwiftUI
    import Testing
    import TestCommonsUI

    extension RenderingTests {
        @MainActor
        struct HostedViewTests {
            private struct TestFailure: Error {}

            #if HOSTING_APPKIT
                @Test func hostedFramesRenderAndClose() throws {
                    let size = CGSize(width: 40, height: 40)
                    let blank = HostedView(Color.clear, size: size)
                    defer { blank.close() }
                    let reference = try blank.render()
                    let filled = HostedView(Color.red, size: size)
                    defer { filled.close() }
                    #expect(try filled.rendersDifferently(from: reference))
                    #expect(try !blank.rendersDifferently(from: reference))
                    #expect(
                        filled.waitForStableRender(
                            timeout: .seconds(2), minimumFrames: 2, requiredStableFrames: 2))
                    filled.close()
                    filled.close()
                    #expect(throws: RenderingError.closed) { try filled.render() }
                    #expect(throws: RenderingError.closed) { try filled.renderPNG() }
                    #expect(throws: RenderingError.closed) { try filled.rendersDifferently(from: reference) }
                    #expect(!filled.waitForStableRender(timeout: .zero))
                }

                @Test func referencesOfAnotherSizeAreRejected() throws {
                    let small = HostedView(Color.red, size: CGSize(width: 10, height: 10), scale: 1)
                    defer { small.close() }
                    let large = HostedView(Color.blue, size: CGSize(width: 20, height: 10), scale: 1)
                    defer { large.close() }
                    let reference = try small.render()
                    #expect(
                        throws: RenderingError.sizeMismatch(
                            first: CGSize(width: 20, height: 10), second: CGSize(width: 10, height: 10))
                    ) {
                        try large.rendersDifferently(from: reference)
                    }
                }

                @Test func appearanceOverridesReachTheRenderedPixels() throws {
                    let size = CGSize(width: 40, height: 20)
                    let light = HostedView(
                        Color.primary, size: size, scale: 1, appearance: HostedAppearance(colorScheme: .light))
                    defer { light.close() }
                    let dark = HostedView(
                        Color.primary, size: size, scale: 1, appearance: HostedAppearance(colorScheme: .dark))
                    defer { dark.close() }
                    #expect(try dark.rendersDifferently(from: light.render()))

                    let stripes = HStack(spacing: 0) {
                        Color.red
                        Color.blue
                    }
                    let leftToRight = HostedView(
                        stripes, size: size, scale: 1, appearance: HostedAppearance(layoutDirection: .leftToRight))
                    defer { leftToRight.close() }
                    let rightToLeft = HostedView(
                        stripes, size: size, scale: 1,
                        appearance: HostedAppearance(layoutDirection: .rightToLeft, dynamicTypeSize: .large))
                    defer { rightToLeft.close() }
                    #expect(try rightToLeft.rendersDifferently(from: leftToRight.render()))
                }

                @Test func fittingWidthUsesTheIdealHeight() throws {
                    let hosted = try HostedView(Color.red.frame(height: 30), fittingWidth: 50, scale: 1)
                    defer { hosted.close() }
                    #expect(hosted.window.frame.size == CGSize(width: 50, height: 30))
                    #expect(throws: RenderingError.invalidSize(CGSize(width: 50, height: 0))) {
                        try HostedView(Color.red.frame(height: 0), fittingWidth: 50)
                    }
                }

                @Test func scopedHostingClosesAfterTheBody() throws {
                    let size = CGSize(width: 20, height: 20)
                    let hosted = try HostedView.withHostedView(Color.red, size: size, scale: 1) { hosted in
                        _ = try hosted.render()
                        return hosted
                    }
                    #expect(throws: RenderingError.closed) { try hosted.render() }
                    #expect(throws: TestFailure.self) {
                        try HostedView.withHostedView(Color.red, size: size) { _ in throw TestFailure() }
                    }
                }

                @Test(arguments: [1.0, 2.0])
                func fixedScaleSetsPixelSize(scale: CGFloat) throws {
                    let hosted = HostedView(Color.red, size: CGSize(width: 30, height: 20), scale: scale)
                    defer { hosted.close() }
                    #expect(try hosted.render().pixelSize == CGSize(width: 30 * scale, height: 20 * scale))
                    #expect(pngPixelSize(try hosted.renderPNG()) == CGSize(width: 30 * scale, height: 20 * scale))
                }
            #else
                // Package tests on iOS run without a host app, where SwiftUI never builds a
                // hosted hierarchy. Renders must report that instead of returning blank pixels.
                @Test func hostlessRendersThrow() throws {
                    let hosted = HostedView(Color.red, size: CGSize(width: 40, height: 40), scale: 1)
                    defer { hosted.close() }
                    let reference = try ViewRendering.renderedFrame(
                        rendering: Color.clear, size: CGSize(width: 40, height: 40))
                    #expect(throws: RenderingError.notDrawn) { try hosted.render() }
                    #expect(throws: RenderingError.notDrawn) { try hosted.renderPNG() }
                    #expect(throws: RenderingError.notDrawn) { try hosted.rendersDifferently(from: reference) }
                    #expect(!hosted.waitForStableRender(timeout: .milliseconds(100)))
                }
            #endif
        }
    }
#endif
