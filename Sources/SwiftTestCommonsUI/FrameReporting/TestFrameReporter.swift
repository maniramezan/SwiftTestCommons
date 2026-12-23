#if canImport(SwiftUI)
    import SwiftUI

    /// Measures the modified view behind its content and publishes the frame as a preference.
    struct TestFrameReporter: ViewModifier {
        let id: ReportedFrameID

        func body(content: Content) -> some View {
            content.background {
                GeometryReader { geometry in
                    // The root fills its window, so global coordinates are the render's own.
                    Color.clear.preference(key: ReportedFramesKey.self, value: [id: geometry.frame(in: .global)])
                }
            }
        }
    }
#endif
