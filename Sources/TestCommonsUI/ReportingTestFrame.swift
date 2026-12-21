#if canImport(SwiftUI)
    import SwiftUI

    extension View {
        /// Reports this view's frame to the ``HostedView`` that hosts it.
        ///
        /// Read the frames with ``HostedView/reportedFrames()``. The modifier adds a clear
        /// background, so it changes neither layout nor pixels, and does nothing outside a
        /// ``HostedView``. Lazy containers report only the children they have built.
        ///
        /// It compiles on every Apple platform, so shared fixture views can use it. Reading the
        /// frames needs ``HostedView``, which watchOS does not have.
        /// - Parameter id: An identifier that is unique among the reporting views of one host.
        ///   When two views share an identifier, the later one in the view tree wins.
        /// - Returns: A view that reports its frame.
        public func reportingTestFrame(_ id: some Hashable & Sendable) -> some View {
            modifier(TestFrameReporter(id: ReportedFrameID(id)))
        }
    }
#endif
