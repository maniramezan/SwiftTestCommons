#if HOSTING
    import SwiftUI
    #if HOSTING_APPKIT
        import AppKit
    #else
        import UIKit
    #endif

    /// Owns a window that hosts a SwiftUI view, so a test can render and inspect it.
    ///
    /// The window is an `NSWindow` on macOS and a `UIWindow` on iOS, Mac Catalyst, tvOS, and
    /// visionOS. watchOS has neither, so this type does not exist there; use
    /// ``ViewRendering/renderedFrame(rendering:size:scale:appearance:)`` instead.
    ///
    /// On UIKit platforms, SwiftUI builds a hosted hierarchy only in a test target with a host
    /// application. In a hostless package test bundle, renders throw ``RenderingError/notDrawn``.
    ///
    /// Call ``close()`` when finished, or use
    /// ``withHostedView(_:size:visible:scale:appearance:_:)-8n2y8`` to
    /// close automatically. A host that is released without being closed closes itself on the
    /// main actor. Serialize tests that pump the main run loop.
    ///
    /// ## Topics
    ///
    /// ### Hosting a view
    /// - ``init(_:size:visible:scale:appearance:)``
    /// - ``init(_:fittingWidth:visible:scale:appearance:)``
    /// - ``close()``
    ///
    /// ### Accessing the hierarchy
    /// - ``content``
    /// - ``view``
    /// - ``window``
    /// - ``reportedFrames()``
    ///
    /// ### Rendering
    /// - ``render()``
    /// - ``renderPNG()``
    ///
    /// ### Waiting for stable pixels
    /// - ``waitForStableRender(timeout:minimumFrames:requiredStableFrames:pollInterval:)-1ywp2``
    /// - ``waitForStableRender(timeout:minimumFrames:requiredStableFrames:pollInterval:)-8s8j6``
    ///
    /// ### Comparing with a reference
    /// - ``rendersDifferently(from:)``
    /// - ``matches(_:channelTolerance:maximumDifferingFraction:)``
    @MainActor
    public final class HostedView<Content: View> {
        #if HOSTING_APPKIT
            /// The window that owns the hierarchy: an `NSWindow` on macOS, a `UIWindow` elsewhere.
            ///
            /// Use ``close()`` to take it down. On UIKit platforms its `rootViewController` is the
            /// `UIHostingController`.
            public let window: NSWindow
        #else
            /// The window that owns the hierarchy: an `NSWindow` on macOS, a `UIWindow` elsewhere.
            ///
            /// Use ``close()`` to take it down. On UIKit platforms its `rootViewController` is the
            /// `UIHostingController`.
            public let window: UIWindow
        #endif
        private let controller: HostingController<RenderRoot<Content>>
        private let scale: CGFloat?
        private var closed = false

        /// The hosted SwiftUI view. Assign a new value to update the hierarchy in place.
        public var content: Content {
            get { controller.rootView.content }
            set { controller.rootView.content = newValue }
        }

        /// The platform view that draws the content, for platform assertions and for the
        /// ``ViewRendering`` operations on caller-owned views.
        ///
        /// It stays attached to ``window`` until ``close()``.
        public var view: RenderableView { controller.view }

        /// Creates a window hosting the view and performs its initial layout.
        ///
        /// The content fills the window without safe-area insets, so its layout does not depend
        /// on the device's display cutouts.
        /// - Parameters:
        ///   - content: The view to render, including any required environment values.
        ///   - size: The render size in points.
        ///   - visible: Whether to show the window; lazy content may require visibility.
        ///   - scale: The pixels-per-point factor for renders, or nil for the display's scale.
        ///     Pass a fixed value to compare renders across devices.
        ///   - appearance: Overrides such as dark mode or right-to-left layout.
        /// - Precondition: `size` is finite and positive, and `scale` is nil or finite and positive.
        public convenience init(
            _ content: Content, size: CGSize, visible: Bool = true, scale: CGFloat? = nil,
            appearance: RenderAppearance = RenderAppearance()
        ) {
            precondition(size.width.isFinite && size.height.isFinite && size.width > 0 && size.height > 0)
            self.init(
                Self.makeController(content, appearance: appearance), size: size, visible: visible, scale: scale)
        }

        /// Creates a window sized to the content's ideal height at a fixed width.
        ///
        /// The hierarchy that is measured is the one that is rendered, so platform-backed controls
        /// size as they do in an app and the content is built once.
        /// - Parameters:
        ///   - content: The view to render, including any required environment values.
        ///   - width: The width in points.
        ///   - visible: Whether to show the window; lazy content may require visibility.
        ///   - scale: The pixels-per-point factor for renders, or nil for the display's scale.
        ///   - appearance: Overrides applied while measuring and rendering.
        /// - Throws: ``RenderingError/invalidSize(_:)`` when the content reports no finite,
        ///   positive height at that width, as it does in a UIKit test bundle without a host
        ///   application.
        /// - Precondition: `width` is finite and positive, and `scale` is nil or finite and positive.
        public convenience init(
            _ content: Content, fittingWidth width: CGFloat, visible: Bool = true, scale: CGFloat? = nil,
            appearance: RenderAppearance = RenderAppearance()
        ) throws(RenderingError) {
            precondition(width.isFinite && width > 0)
            let controller = Self.makeController(content, appearance: appearance)
            let height = controller.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude)).height
            guard height.isFinite && height > 0 && height < .greatestFiniteMagnitude else {
                throw .invalidSize(CGSize(width: width, height: height))
            }
            self.init(controller, size: CGSize(width: width, height: height), visible: visible, scale: scale)
        }

        private init(
            _ controller: HostingController<RenderRoot<Content>>, size: CGSize, visible: Bool, scale: CGFloat?
        ) {
            precondition(scale.map { $0.isFinite && $0 > 0 } ?? true)
            self.controller = controller
            self.scale = scale
            let frame = CGRect(origin: .zero, size: size)
            controller.view.frame = frame
            #if HOSTING_APPKIT
                window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
                // ARC owns the window; AppKit would otherwise release it once more on `NSWindow.close()`.
                window.isReleasedWhenClosed = false
                window.contentView = controller.view
                if visible {
                    window.orderFront(nil)
                }
                window.layoutIfNeeded()
            #else
                // In a scene-based host app, a window without a scene is never displayed.
                if let scene = UIApplication.shared.connectedScenes.lazy.compactMap({ $0 as? UIWindowScene }).first {
                    window = UIWindow(windowScene: scene)
                    window.frame = frame
                } else {
                    window = UIWindow(frame: frame)
                }
                window.rootViewController = controller
                window.isHidden = !visible
                controller.view.setNeedsLayout()
            #endif
            layoutView()
        }

        isolated deinit {
            close()
        }

        /// Takes the window down and detaches the hosted hierarchy.
        ///
        /// Repeat calls are harmless. Further renders throw ``RenderingError/closed``.
        public func close() {
            guard !closed else { return }
            closed = true
            #if HOSTING_APPKIT
                window.contentView = nil
                window.orderOut(nil)
            #else
                window.isHidden = true
                window.rootViewController = nil
                window.windowScene = nil
            #endif
        }

        /// The frames of the views marked with ``SwiftUICore/View/reportingTestFrame(_:)``.
        ///
        /// Performs layout first. Frames are in points from the top-left corner of the render, and
        /// `x` grows to the right in both layout directions.
        /// - Returns: The frames by the identifier each view was given; empty when no view reports.
        /// - Throws: ``RenderingError/closed`` after ``close()``.
        public func reportedFrames() throws(RenderingError) -> [AnyHashable: CGRect] {
            guard !closed else { throw .closed }
            layoutView()
            return controller.rootView.reportedFrames.frames
        }

        /// Performs layout and captures the current frame at the configured scale.
        /// - Returns: The rendered pixels.
        /// - Throws: ``RenderingError/closed`` after ``close()``, or the errors of
        ///   ``ViewRendering/renderedFrame(of:scale:)``, such as ``RenderingError/notDrawn`` in a
        ///   UIKit test bundle without a host application.
        public func render() throws(RenderingError) -> RenderedFrame {
            guard !closed else { throw .closed }
            return try ViewRendering.renderedFrame(of: view, scale: scale)
        }

        /// Performs layout, captures the current frame, and encodes it as a PNG.
        ///
        /// Prefer ``render()`` when the result is only compared: encoding costs more than the capture.
        /// - Returns: PNG bytes.
        /// - Throws: The errors of ``render()``, or ``RenderingError/encodingFailed``.
        public func renderPNG() throws(RenderingError) -> Data {
            try render().pngData()
        }

        /// Whether the current render differs from a caller-owned blank or reference frame.
        ///
        /// Compares pixels exactly. Use ``matches(_:channelTolerance:maximumDifferingFraction:)``
        /// for a pixel tolerance.
        /// - Parameter reference: A frame produced by the same rendering setup.
        /// - Returns: Whether any pixel differs from the reference.
        /// - Throws: The errors of ``render()``, or ``RenderingError/sizeMismatch(first:second:)``
        ///   when the reference has another pixel size, so a failed or mismatched render can
        ///   never pass for a difference.
        public func rendersDifferently(from reference: RenderedFrame) throws(RenderingError) -> Bool {
            try !matches(reference)
        }

        /// Whether the current render matches a reference frame within the given tolerances.
        /// - Parameters:
        ///   - reference: A frame produced by the same rendering setup.
        ///   - channelTolerance: The largest per-channel difference that still counts as equal.
        ///   - maximumDifferingFraction: The largest fraction of differing pixels, from 0 to 1.
        /// - Returns: Whether few enough pixels differ.
        /// - Throws: The errors of ``render()``, or ``RenderingError/sizeMismatch(first:second:)``
        ///   when the reference has another pixel size.
        /// - Precondition: `maximumDifferingFraction` is from 0 to 1.
        public func matches(
            _ reference: RenderedFrame, channelTolerance: UInt8 = 0, maximumDifferingFraction: Double = 0
        ) throws(RenderingError) -> Bool {
            try RenderComparison.matches(
                render(), reference, channelTolerance: channelTolerance,
                maximumDifferingFraction: maximumDifferingFraction)
        }

        /// Pumps the main run loop until consecutive rendered frames stop changing.
        ///
        /// Samples immediately, then once per `pollInterval`, at one pixel per point. Stability
        /// does not establish that content arrived; compare with a blank reference separately.
        /// Animated views may never stabilize.
        ///
        /// The caller keeps the main actor for the whole wait. Content that arrives through work
        /// queued on the main actor or main queue may not run until the test returns or suspends;
        /// call this from an `async` test to use the overload that suspends instead.
        /// - Parameters:
        ///   - timeout: The time budget. The default suits local layout and rendering; pass your
        ///     own for content that depends on slower work. A zero timeout takes one sample.
        ///   - minimumFrames: The number of samples required before success.
        ///   - requiredStableFrames: The number of consecutive identical frames required.
        ///   - pollInterval: The interval between samples.
        /// - Returns: The stable frame at the configured scale.
        /// - Throws: ``RenderingError/unstable`` when frames still changed at the deadline,
        ///   ``RenderingError/closed`` after ``close()``, or the error of the last sample when it
        ///   could not be captured.
        /// - Precondition: `timeout` is not negative; the other values are positive.
        @discardableResult
        public func waitForStableRender(
            timeout: Duration = .seconds(5), minimumFrames: Int = 3, requiredStableFrames: Int = 3,
            pollInterval: Duration = .seconds(1.0 / 60)
        ) throws(RenderingError) -> RenderedFrame {
            let sample = try observeStableFrame(
                timing: StableFrameTiming(
                    timeout: timeout, minimumFrames: minimumFrames, requiredStableFrames: requiredStableFrames,
                    pollInterval: pollInterval),
                capture: captureSample)
            return scale == 1 ? sample : try render()
        }

        /// Suspends between samples until consecutive rendered frames stop changing.
        ///
        /// Behaves like the synchronous overload, except that the main actor stays free between
        /// samples, so tasks and main-queue work that deliver content can run. Other main-actor
        /// tests can run too.
        /// - Parameters:
        ///   - timeout: The time budget. The default suits local layout and rendering; pass your
        ///     own for content that depends on slower work. A zero timeout takes one sample.
        ///   - minimumFrames: The number of samples required before success.
        ///   - requiredStableFrames: The number of consecutive identical frames required.
        ///   - pollInterval: The interval between samples.
        /// - Returns: The stable frame at the configured scale.
        /// - Throws: ``RenderingError/unstable`` when frames still changed at the deadline,
        ///   ``RenderingError/closed`` after ``close()``, ``RenderingError/cancelled`` when the
        ///   task is cancelled, or the error of the last sample when it could not be captured.
        /// - Precondition: `timeout` is not negative; the other values are positive.
        @discardableResult
        public func waitForStableRender(
            timeout: Duration = .seconds(5), minimumFrames: Int = 3, requiredStableFrames: Int = 3,
            pollInterval: Duration = .seconds(1.0 / 60)
        ) async throws(RenderingError) -> RenderedFrame {
            let sample = try await observeStableFrame(
                timing: StableFrameTiming(
                    timeout: timeout, minimumFrames: minimumFrames, requiredStableFrames: requiredStableFrames,
                    pollInterval: pollInterval),
                capture: captureSample)
            return scale == 1 ? sample : try render()
        }

        /// Captures one stability probe. One pixel per point is enough to see a change and is the
        /// cheapest scale to capture.
        private func captureSample(into storage: inout RenderedFrame?) throws(RenderingError) {
            guard !closed else { throw .closed }
            try ViewRendering.capture(view, scale: 1, into: &storage)
        }

        private func layoutView() {
            #if HOSTING_APPKIT
                view.layoutSubtreeIfNeeded()
            #else
                view.layoutIfNeeded()
            #endif
        }

        private static func makeController(
            _ content: Content, appearance: RenderAppearance
        ) -> HostingController<RenderRoot<Content>> {
            let controller = HostingController(rootView: RenderRoot(content: content, appearance: appearance))
            controller.safeAreaRegions = []
            #if HOSTING_APPKIT
                // The caller fixes the window size; by default the content's own size limits resize it.
                controller.sizingOptions = []
            #endif
            controller.apply(appearance)
            return controller
        }
    }
#endif
