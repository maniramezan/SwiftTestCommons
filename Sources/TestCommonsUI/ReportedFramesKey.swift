#if canImport(SwiftUI)
    import SwiftUI

    /// Collects the frames that views report through ``SwiftUICore/View/reportingTestFrame(_:)``.
    struct ReportedFramesKey: PreferenceKey {
        static var defaultValue: [ReportedFrameID: CGRect] { [:] }

        static func reduce(
            value: inout [ReportedFrameID: CGRect], nextValue: () -> [ReportedFrameID: CGRect]
        ) {
            value.merge(nextValue()) { _, latest in latest }
        }
    }
#endif
