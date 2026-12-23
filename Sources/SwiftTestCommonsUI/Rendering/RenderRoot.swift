#if canImport(SwiftUI)
    import SwiftUI

    /// The root every renderer wraps around caller content, so appearance overrides and frame
    /// reporting behave the same whether the content is hosted or drawn offscreen.
    struct RenderRoot<Content: View>: View {
        var content: Content
        let appearance: RenderAppearance
        var reportedFrames = ReportedFrameStore()

        var body: some View {
            content
                .transformEnvironment(\.self) { appearance.apply(to: &$0) }
                .onPreferenceChange(ReportedFramesKey.self) { [reportedFrames] in reportedFrames.replace(with: $0) }
        }
    }
#endif
