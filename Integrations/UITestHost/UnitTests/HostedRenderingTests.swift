import SwiftUI
import Testing
import SwiftTestCommonsUI

/// Exercises the UIKit side of `HostedView`, which draws only inside a host application.
///
/// The package's own test bundle has no host, so it can only check that renders fail there.
@MainActor
@Suite(.serialized)
struct HostedRenderingTests {
    private let size = CGSize(width: 40, height: 20)

    private struct Row: View {
        var body: some View {
            HStack(spacing: 0) {
                Color.red.frame(width: 30, height: 10).reportingTestFrame("first")
                Color.blue.frame(width: 10, height: 10).reportingTestFrame("second")
            }
        }
    }

    /// Reads a trait the way a platform-backed control does.
    private struct TraitReader: UIViewRepresentable {
        let onUpdate: (UITraitCollection) -> Void

        func makeUIView(context: Context) -> UIView { UIView() }

        func updateUIView(_ view: UIView, context: Context) {
            onUpdate(view.traitCollection)
        }
    }

    @Test(arguments: [1.0, 2.0])
    func `hosted content is drawn at the requested scale`(scale: CGFloat) throws {
        let blank = try withHostedView(Color.white, size: size, scale: scale) { try $0.render() }
        let hosted = HostedView(Color.red, size: size, scale: scale)
        defer { hosted.close() }
        #expect(try hosted.render().pixelSize == CGSize(width: 40 * scale, height: 20 * scale))
        #expect(try !hosted.matches(blank))
        #expect(try hosted.waitForStableRender() == hosted.render())
    }

    @Test func `content fills the window without safe area insets`() throws {
        let hosted = HostedView(Color.red.reportingTestFrame("content"), size: size, scale: 1)
        defer { hosted.close() }
        #expect(try hosted.reportedFrames() == ["content": CGRect(origin: .zero, size: size)])
        let bytes = Array(try hosted.render().pixelData)
        #expect(Array(bytes.prefix(4)) == Array(bytes.suffix(4)))
    }

    @Test func `fitting a width uses the ideal height`() throws {
        let hosted = try HostedView(Color.red.frame(height: 30), fittingWidth: 50, scale: 1)
        defer { hosted.close() }
        #expect(hosted.view.bounds.size == CGSize(width: 50, height: 30))
        #expect(try hosted.render().pixelSize == CGSize(width: 50, height: 30))
    }

    @Test func `larger text needs more height`() throws {
        let text = Text("Several words that wrap")
        let small = try HostedView(text, fittingWidth: 120, appearance: RenderAppearance(dynamicTypeSize: .small))
        defer { small.close() }
        let large = try HostedView(
            text, fittingWidth: 120, appearance: RenderAppearance(dynamicTypeSize: .accessibility3))
        defer { large.close() }
        #expect(large.view.bounds.height > small.view.bounds.height)
    }

    @Test func `platform views receive every trait override`() throws {
        var traits: UITraitCollection?
        let appearance = RenderAppearance(
            colorScheme: .dark, colorSchemeContrast: .increased, layoutDirection: .rightToLeft,
            dynamicTypeSize: .accessibility1, legibilityWeight: .bold, horizontalSizeClass: .compact,
            verticalSizeClass: .compact)
        let hosted = HostedView(TraitReader { traits = $0 }, size: size, scale: 1, appearance: appearance)
        defer { hosted.close() }
        try hosted.waitForStableRender()
        let received = try #require(traits)
        #expect(received.userInterfaceStyle == .dark)
        #expect(received.accessibilityContrast == .high)
        #expect(received.layoutDirection == .rightToLeft)
        #expect(received.preferredContentSizeCategory == .accessibilityMedium)
        #expect(received.legibilityWeight == .bold)
        #expect(received.horizontalSizeClass == .compact)
        #expect(received.verticalSizeClass == .compact)
    }

    @Test(arguments: [LayoutDirection.leftToRight, .rightToLeft])
    func `reported frames are physical in both layout directions`(direction: LayoutDirection) throws {
        let frames = try withHostedView(Row(), size: size, appearance: RenderAppearance(layoutDirection: direction)) {
            try $0.reportedFrames()
        }
        let first = try #require(frames["first"])
        let second = try #require(frames["second"])
        #expect((first.minX < second.minX) == (direction == .leftToRight))
    }

    @Test func `suspending waits return the stable frame`() async throws {
        let isDrawn = try await withHostedView(Color.red, size: size, scale: 1) { hosted in
            try await hosted.waitForStableRender().pixelData.contains { $0 != 0 }
        }
        #expect(isDrawn)
    }

    @Test func `releasing without closing takes the window down`() {
        var hosted: HostedView<Color>? = HostedView(Color.red, size: size)
        let window = hosted?.window
        #expect(window?.isHidden == false)
        hosted = nil
        #expect(window?.isHidden == true)
        #expect(window?.rootViewController == nil)
    }
}
