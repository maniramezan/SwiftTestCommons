#if HOSTING_APPKIT
    import SwiftUI
    import Testing
    import SwiftTestCommonsUI

    extension RenderingTests {
        @MainActor
        struct ReportingTestFrameTests {
            private struct Row: View {
                var showsSecond = true

                var body: some View {
                    HStack(spacing: 0) {
                        Color.red.frame(width: 30, height: 10).reportingTestFrame("first")
                        if showsSecond {
                            Color.blue.frame(width: 10, height: 10).reportingTestFrame(2)
                        }
                    }
                }
            }

            private let size = CGSize(width: 60, height: 40)

            @Test func `frames are measured from the top left corner of the hosted view`() throws {
                let stack = VStack(spacing: 0) {
                    Color.red.frame(height: 10).reportingTestFrame("top")
                    Color.blue.frame(height: 30).reportingTestFrame("bottom")
                }
                let frames = try withHostedView(stack, size: size) { try $0.reportedFrames() }
                #expect(
                    frames == [
                        "top": CGRect(x: 0, y: 0, width: 60, height: 10),
                        "bottom": CGRect(x: 0, y: 10, width: 60, height: 30),
                    ])
            }

            @Test(arguments: [LayoutDirection.leftToRight, .rightToLeft])
            func `horizontal positions are physical in both layout directions`(direction: LayoutDirection) throws {
                let frames = try withHostedView(
                    Row(), size: size, appearance: RenderAppearance(layoutDirection: direction)
                ) {
                    try $0.reportedFrames()
                }
                let first = try #require(frames["first"])
                let second = try #require(frames[2])
                #expect(first.size == CGSize(width: 30, height: 10))
                #expect((first.minX < second.minX) == (direction == .leftToRight))
            }

            @Test func `a view removed from the content stops reporting its frame`() throws {
                let hosted = HostedView(Row(), size: size)
                defer { hosted.close() }
                #expect(try hosted.reportedFrames().count == 2)
                hosted.content = Row(showsSecond: false)
                try hosted.waitForStableRender()
                #expect(try hosted.reportedFrames().keys.map { $0 } == ["first"])
            }

            @Test func `the later of two views with the same identifier wins`() throws {
                let stack = VStack(spacing: 0) {
                    Color.red.frame(height: 10).reportingTestFrame("same")
                    Color.blue.frame(height: 30).reportingTestFrame("same")
                }
                let frames = try withHostedView(stack, size: size) { try $0.reportedFrames() }
                #expect(frames == ["same": CGRect(x: 0, y: 10, width: 60, height: 30)])
            }

            @Test func `reporting a frame changes no pixels, and unmarked content reports nothing`() throws {
                let plain = try ViewRendering.renderedFrame(rendering: Text("Ready"), size: size)
                let reporting = try ViewRendering.renderedFrame(
                    rendering: Text("Ready").reportingTestFrame("text"), size: size)
                #expect(plain == reporting)
                #expect(try withHostedView(Text("Ready"), size: size) { try $0.reportedFrames() }.isEmpty)
            }
        }
    }
#endif
