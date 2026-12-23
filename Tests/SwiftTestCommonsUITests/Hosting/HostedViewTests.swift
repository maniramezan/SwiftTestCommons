#if HOSTING
    import Foundation
    import SwiftUI
    import Testing
    import SwiftTestCommonsUI

    extension RenderingTests {
        @MainActor
        struct HostedViewTests {
            #if HOSTING_APPKIT
                /// Shows a second color once its task has run.
                private struct LateContent: View {
                    @State private var arrived = false

                    var body: some View {
                        (arrived ? Color.blue : Color.red).task {
                            try? await Task.sleep(for: .milliseconds(20))
                            arrived = true
                        }
                    }
                }

                private let size = CGSize(width: 40, height: 40)

                @Test func `a filled view does not match a blank reference, and a blank view does`() throws {
                    let blank = HostedView(Color.clear, size: size)
                    defer { blank.close() }
                    let reference = try blank.render()
                    let filled = HostedView(Color.red, size: size)
                    defer { filled.close() }
                    #expect(try !filled.matches(reference))
                    #expect(try blank.matches(reference))
                }

                @Test func `every operation throws after the host is closed, and closing twice is safe`() async throws {
                    let hosted = HostedView(Color.red, size: size, scale: 1)
                    let reference = try hosted.render()
                    hosted.close()
                    hosted.close()
                    #expect(hosted.window.contentView == nil)
                    #expect(throws: RenderingError.closed) { try hosted.render() }
                    #expect(throws: RenderingError.closed) { try hosted.renderPNG() }
                    #expect(throws: RenderingError.closed) { try hosted.matches(reference) }
                    #expect(throws: RenderingError.closed) { try hosted.reportedFrames() }
                    #expect(throws: RenderingError.closed) { try waitSynchronously(hosted) }
                    await #expect(throws: RenderingError.closed) { try await hosted.waitForStableRender() }
                }

                @Test func `releasing a host without closing it takes its window down`() {
                    var hosted: HostedView<Color>? = HostedView(Color.red, size: size)
                    let window = hosted?.window
                    #expect(window?.isVisible == true)
                    hosted = nil
                    #expect(window?.isVisible == false)
                    #expect(window?.contentView == nil)
                }

                @Test func `a host with a hidden window still renders pixels`() throws {
                    let hosted = HostedView(Color.red, size: size, visible: false, scale: 1)
                    defer { hosted.close() }
                    #expect(!hosted.window.isVisible)
                    #expect(try hosted.render().pixelData.contains { $0 != 0 })
                }

                @Test func `matching a reference of another size throws a size mismatch`() throws {
                    let small = HostedView(Color.red, size: CGSize(width: 10, height: 10), scale: 1)
                    defer { small.close() }
                    let large = HostedView(Color.blue, size: CGSize(width: 20, height: 10), scale: 1)
                    defer { large.close() }
                    let reference = try small.render()
                    let mismatch = RenderingError.sizeMismatch(
                        first: CGSize(width: 20, height: 10), second: CGSize(width: 10, height: 10))
                    #expect(throws: mismatch) { try large.matches(reference) }
                }

                @Test func `matching honors the channel tolerance and the maximum differing fraction`() throws {
                    let half = HStack(spacing: 0) {
                        Color.red
                        Color.blue
                    }
                    let hosted = HostedView(half, size: size, scale: 1)
                    defer { hosted.close() }
                    let red = HostedView(Color.red, size: size, scale: 1)
                    defer { red.close() }
                    let reference = try red.render()
                    #expect(try !hosted.matches(reference))
                    #expect(try !hosted.matches(reference, maxDifferingFraction: 0.49))
                    #expect(try hosted.matches(reference, maxDifferingFraction: 0.5))
                    #expect(try hosted.matches(reference, channelTolerance: 255))
                }

                @Test func `assigning new content changes the render`() throws {
                    let hosted = HostedView(Color.red, size: size, scale: 1)
                    defer { hosted.close() }
                    let red = try hosted.render()
                    hosted.content = Color.blue
                    #expect(hosted.content == Color.blue)
                    #expect(try hosted.waitForStableRender() != red)
                }

                @Test func `fitting a width gives the window, view, and render the content's ideal height`() throws {
                    let hosted = try HostedView(Color.red.frame(height: 30), fittingWidth: 50, scale: 1)
                    defer { hosted.close() }
                    #expect(hosted.window.frame.size == CGSize(width: 50, height: 30))
                    #expect(hosted.view.frame.size == CGSize(width: 50, height: 30))
                    #expect(try hosted.render().pixelSize == CGSize(width: 50, height: 30))
                }

                @Test func `text fitted to a narrow width wraps and grows taller`() throws {
                    let text = Text("A sentence that needs several lines in a narrow window")
                    let wide = try HostedView(text, fittingWidth: 600)
                    defer { wide.close() }
                    let narrow = try HostedView(text, fittingWidth: 80)
                    defer { narrow.close() }
                    #expect(narrow.view.frame.height > wide.view.frame.height * 2)
                }

                @Test func `fitting content without a height throws an invalid size error`() {
                    #expect(throws: RenderingError.invalidSize(CGSize(width: 50, height: 0))) {
                        try HostedView(Color.red.frame(height: 0), fittingWidth: 50)
                    }
                }

                @Test func `content larger than the window keeps the requested size`() throws {
                    let hosted = HostedView(Color.red.frame(width: 300, height: 300), size: size, scale: 1)
                    defer { hosted.close() }
                    #expect(try hosted.render().pixelSize == size)
                    #expect(hosted.window.frame.size == size)
                }

                @Test(arguments: [1.0, 2.0])
                func `a fixed scale sets the pixel size of every kind of render`(scale: CGFloat) throws {
                    let hosted = HostedView(Color.red, size: CGSize(width: 30, height: 20), scale: scale)
                    defer { hosted.close() }
                    let expected = CGSize(width: 30 * scale, height: 20 * scale)
                    #expect(try hosted.render().pixelSize == expected)
                    #expect(pngPixelSize(try hosted.renderPNG()) == expected)
                    #expect(try hosted.waitForStableRender().pixelSize == expected)
                }

                @Test func `a zero timeout is unstable unless one stable frame is enough`() throws {
                    let hosted = HostedView(Color.red, size: size, scale: 1)
                    defer { hosted.close() }
                    #expect(throws: RenderingError.unstable) { try hosted.waitForStableRender(timeout: .zero) }
                    let frame = try hosted.waitForStableRender(
                        timeout: .zero, minFrames: 1, requiredStableFrames: 1)
                    #expect(try frame == hosted.render())
                }

                @Test func `the suspending wait lets a view's task deliver its content`() async throws {
                    let hosted = HostedView(LateContent(), size: size, scale: 1)
                    defer { hosted.close() }
                    let early = try hosted.render()
                    let settled = try await hosted.waitForStableRender(minFrames: 10)
                    #expect(settled != early)
                }

                /// Calls the overload that keeps the main actor, which `async` code cannot pick directly.
                @discardableResult
                private func waitSynchronously(_ hosted: HostedView<Color>) throws -> RenderedFrame {
                    try hosted.waitForStableRender()
                }
            #else
                // Package tests on iOS run without a host app, where SwiftUI never builds a
                // hosted hierarchy. Renders must report that instead of returning blank pixels.
                @Test func `every render throws when the tests have no host app`() throws {
                    let hosted = HostedView(Color.red, size: CGSize(width: 40, height: 40), scale: 1)
                    defer { hosted.close() }
                    let reference = try ViewRendering.renderedFrame(
                        rendering: Color.clear, size: CGSize(width: 40, height: 40))
                    #expect(throws: RenderingError.notDrawn) { try hosted.render() }
                    #expect(throws: RenderingError.notDrawn) { try hosted.renderPNG() }
                    #expect(throws: RenderingError.notDrawn) { try hosted.matches(reference) }
                    #expect(throws: RenderingError.notDrawn) {
                        try hosted.waitForStableRender(timeout: .milliseconds(100))
                    }
                }
            #endif
        }
    }
#endif
