#if canImport(SwiftUI)
    import Foundation
    import SwiftUI
    #if HOSTING_APPKIT
        import AppKit
    #elseif HOSTING_UIKIT
        import UIKit
    #endif

    /// Rendering operations for SwiftUI content and caller-owned platform views.
    ///
    /// The offscreen renderers work in any test bundle on every Apple platform, including
    /// watchOS. The platform-view operations need AppKit or UIKit, so they are unavailable on
    /// watchOS, and on UIKit platforms they need a test target with a host application.
    /// Keep views attached to their owning window until observation finishes.
    ///
    /// ## Topics
    ///
    /// ### Rendering SwiftUI content offscreen
    /// - ``renderedFrame(rendering:size:scale:appearance:)``
    /// - ``renderedFrame(rendering:fittingWidth:scale:appearance:)``
    /// - ``pngData(rendering:size:scale:appearance:)``
    /// - ``pngData(rendering:fittingWidth:scale:appearance:)``
    ///
    /// ### Rendering caller-owned platform views
    /// - ``renderedFrame(of:scale:)``
    /// - ``pngData(of:scale:)``
    ///
    /// ### Waiting for a caller-owned view
    /// - ``waitForStableRender(_:scale:timeout:minFrames:requiredStableFrames:pollInterval:)-2hxhj``
    /// - ``waitForStableRender(_:scale:timeout:minFrames:requiredStableFrames:pollInterval:)-5v5vp``
    @MainActor
    public enum ViewRendering {
        /// Renders SwiftUI content offscreen with `ImageRenderer`, without a window.
        ///
        /// Works in hostless test bundles on every platform. Views backed by platform
        /// controls, such as lists, scroll views, and text fields, render as placeholders;
        /// use ``HostedView`` in a hosted test target for those.
        /// - Parameters:
        ///   - content: The view to render, including any required environment values.
        ///   - size: The frame size in points.
        ///   - scale: The pixels-per-point factor; defaults to 1 so the pixel size does not
        ///     depend on the test device.
        ///   - appearance: Overrides such as dark mode or right-to-left layout.
        /// - Returns: The rendered pixels.
        /// - Throws: ``RenderingError/captureFailed`` when SwiftUI produces no image.
        /// - Precondition: `size` and `scale` are finite and positive.
        public static func renderedFrame<Content: View>(
            rendering content: Content, size: CGSize, scale: CGFloat = 1,
            appearance: RenderAppearance = RenderAppearance()
        ) throws(RenderingError) -> RenderedFrame {
            precondition(
                size.width.isFinite && size.height.isFinite && size.width > 0 && size.height > 0,
                "A render size must be finite and positive")
            let root = RenderRoot(content: content, appearance: appearance)
            return try offscreenFrame(root.frame(width: size.width, height: size.height), scale: scale)
        }

        /// Renders SwiftUI content offscreen at its ideal height for a fixed width.
        ///
        /// Has the same limits as ``renderedFrame(rendering:size:scale:appearance:)``.
        /// - Parameters:
        ///   - content: The view to render, including any required environment values.
        ///   - width: The width in points.
        ///   - scale: The pixels-per-point factor; defaults to 1 so the pixel size does not
        ///     depend on the test device.
        ///   - appearance: Overrides applied while measuring and rendering.
        /// - Returns: The rendered pixels.
        /// - Throws: ``RenderingError/invalidSize(_:)`` when the content has no finite, positive
        ///   height at that width, or ``RenderingError/captureFailed`` when SwiftUI produces no image.
        /// - Precondition: `width` and `scale` are finite and positive.
        public static func renderedFrame<Content: View>(
            rendering content: Content, fittingWidth width: CGFloat, scale: CGFloat = 1,
            appearance: RenderAppearance = RenderAppearance()
        ) throws(RenderingError) -> RenderedFrame {
            precondition(width.isFinite && width > 0, "A render width must be finite and positive")
            let root = RenderRoot(content: content, appearance: appearance)
            return try offscreenFrame(
                root.frame(width: width).fixedSize(horizontal: false, vertical: true), scale: scale)
        }

        /// Renders SwiftUI content offscreen and encodes it as a PNG.
        ///
        /// Prefer ``renderedFrame(rendering:size:scale:appearance:)`` when the result is only compared.
        /// - Parameters:
        ///   - content: The view to render, including any required environment values.
        ///   - size: The frame size in points.
        ///   - scale: The pixels-per-point factor; defaults to 1 so the pixel size does not
        ///     depend on the test device.
        ///   - appearance: Overrides such as dark mode or right-to-left layout.
        /// - Returns: PNG bytes.
        /// - Throws: ``RenderingError/captureFailed`` when SwiftUI produces no image, or
        ///   ``RenderingError/encodingFailed`` when it cannot be encoded.
        /// - Precondition: `size` and `scale` are finite and positive.
        public static func pngData<Content: View>(
            rendering content: Content, size: CGSize, scale: CGFloat = 1,
            appearance: RenderAppearance = RenderAppearance()
        ) throws(RenderingError) -> Data {
            try renderedFrame(rendering: content, size: size, scale: scale, appearance: appearance).pngData()
        }

        /// Renders SwiftUI content offscreen at its ideal height for a fixed width, as a PNG.
        ///
        /// Prefer ``renderedFrame(rendering:fittingWidth:scale:appearance:)`` when the result is
        /// only compared.
        /// - Parameters:
        ///   - content: The view to render, including any required environment values.
        ///   - width: The width in points.
        ///   - scale: The pixels-per-point factor; defaults to 1 so the pixel size does not
        ///     depend on the test device.
        ///   - appearance: Overrides applied while measuring and rendering.
        /// - Returns: PNG bytes.
        /// - Throws: The errors of ``renderedFrame(rendering:fittingWidth:scale:appearance:)``, or
        ///   ``RenderingError/encodingFailed`` when the render cannot be encoded.
        /// - Precondition: `width` and `scale` are finite and positive.
        public static func pngData<Content: View>(
            rendering content: Content, fittingWidth width: CGFloat, scale: CGFloat = 1,
            appearance: RenderAppearance = RenderAppearance()
        ) throws(RenderingError) -> Data {
            try renderedFrame(rendering: content, fittingWidth: width, scale: scale, appearance: appearance)
                .pngData()
        }

        /// Renders a view at the size SwiftUI gives it for an unspecified proposal.
        static func offscreenFrame<Content: View>(
            _ content: Content, scale: CGFloat
        ) throws(RenderingError) -> RenderedFrame {
            precondition(scale.isFinite && scale > 0, "A render scale must be finite and positive")
            var storage: RenderedFrame?
            var failure: RenderingError? = .captureFailed
            // `ImageRenderer.cgImage` reuses an uncleared buffer, so transparent pixels can keep a
            // previous render's content. Drawing into a zeroed buffer starts from transparent pixels.
            ImageRenderer(content: content).render(rasterizationScale: scale) { size, draw in
                guard let pixels = pixelSize(of: size, scale: scale) else {
                    failure = .invalidSize(size)
                    return
                }
                let drawn = RenderedFrame.fill(&storage, pixelWidth: pixels.width, pixelHeight: pixels.height) {
                    let context = RenderedFrame.bitmapContext(
                        $0, pixelWidth: pixels.width, pixelHeight: pixels.height)
                    context?.scaleBy(x: scale, y: scale)
                    context.map(draw)
                    return context != nil
                }
                failure = drawn ? nil : .captureFailed
            }
            guard failure == nil, let storage else {
                throw failure ?? .captureFailed
            }
            return storage
        }

        /// The whole pixels that cover a size in points, or nil when the size is empty or not finite.
        static func pixelSize(of size: CGSize, scale: CGFloat) -> (width: Int, height: Int)? {
            let width = (size.width * scale).rounded(.up)
            let height = (size.height * scale).rounded(.up)
            guard width.isFinite && height.isFinite && width >= 1 && height >= 1 else {
                return nil
            }
            return (Int(width), Int(height))
        }

        #if HOSTING
            /// Lays out and captures a platform view with the platform's native capture API.
            /// - Parameters:
            ///   - view: An attached view whose bounds define the output size.
            ///   - scale: The pixels-per-point factor, or nil for the display's scale. Pass a
            ///     fixed value to compare renders across devices.
            /// - Returns: The rendered pixels.
            /// - Throws: ``RenderingError/invalidSize(_:)`` when the view's bounds are empty,
            ///   ``RenderingError/notDrawn`` when the platform does not draw the hierarchy, such
            ///   as in a UIKit test bundle without a host application, or
            ///   ``RenderingError/captureFailed`` when no bitmap can be created.
            /// - Precondition: `scale` is nil or finite and positive.
            public static func renderedFrame(
                of view: RenderableView, scale: CGFloat? = nil
            ) throws(RenderingError) -> RenderedFrame {
                var storage: RenderedFrame?
                try capture(view, scale: scale, into: &storage)
                guard let storage else { throw .captureFailed }
                return storage
            }

            /// Lays out and captures a platform view, then encodes it as a PNG.
            ///
            /// Prefer ``renderedFrame(of:scale:)`` when the result is only compared.
            /// - Parameters:
            ///   - view: An attached view whose bounds define the output size.
            ///   - scale: The pixels-per-point factor, or nil for the display's scale. Pass a
            ///     fixed value to compare renders across devices.
            /// - Returns: PNG bytes.
            /// - Throws: The errors of ``renderedFrame(of:scale:)``, or
            ///   ``RenderingError/encodingFailed`` when the capture cannot be encoded.
            /// - Precondition: `scale` is nil or finite and positive.
            public static func pngData(of view: RenderableView, scale: CGFloat? = nil) throws(RenderingError) -> Data {
                try renderedFrame(of: view, scale: scale).pngData()
            }

            /// Pumps the main run loop until consecutive renders of a caller-owned view match.
            ///
            /// Stable pixels may be blank. Serialize tests that pump the run loop. The caller keeps
            /// the main actor for the whole wait; call this from an `async` test to use the
            /// overload that suspends instead.
            /// - Parameters:
            ///   - view: The caller-owned, attached platform view to observe.
            ///   - scale: The pixels-per-point factor of the returned frame, or nil for the
            ///     display's scale. Samples always use one pixel per point.
            ///   - timeout: The time budget. The default suits local layout and rendering; pass
            ///     your own for content that depends on slower work. A zero timeout takes one sample.
            ///   - minFrames: The number of samples required before success.
            ///   - requiredStableFrames: The number of consecutive identical frames required.
            ///   - pollInterval: The interval between samples.
            /// - Returns: The stable frame at `scale`.
            /// - Throws: ``RenderingError/unstable`` when frames still changed at the deadline,
            ///   or the error of the last sample when it could not be captured.
            /// - Precondition: `scale` is nil or finite and positive, `timeout` is not negative, and
            ///   the other values are positive.
            @discardableResult
            public static func waitForStableRender(
                _ view: RenderableView, scale: CGFloat? = nil, timeout: Duration = .seconds(5),
                minFrames: Int = 3, requiredStableFrames: Int = 3,
                pollInterval: Duration = .seconds(1.0 / 60)
            ) throws(RenderingError) -> RenderedFrame {
                let sample = try observeStableFrame(
                    timing: StableFrameTiming(
                        timeout: timeout, minFrames: minFrames,
                        requiredStableFrames: requiredStableFrames, pollInterval: pollInterval)
                ) { storage throws(RenderingError) in
                    try capture(view, scale: 1, into: &storage)
                }
                return scale == 1 ? sample : try renderedFrame(of: view, scale: scale)
            }

            /// Suspends between samples until consecutive renders of a caller-owned view match.
            ///
            /// Behaves like the synchronous overload, except that the main actor stays free between
            /// samples, so tasks and main-queue work that deliver content can run.
            /// - Parameters:
            ///   - view: The caller-owned, attached platform view to observe.
            ///   - scale: The pixels-per-point factor of the returned frame, or nil for the
            ///     display's scale. Samples always use one pixel per point.
            ///   - timeout: The time budget. The default suits local layout and rendering; pass
            ///     your own for content that depends on slower work. A zero timeout takes one sample.
            ///   - minFrames: The number of samples required before success.
            ///   - requiredStableFrames: The number of consecutive identical frames required.
            ///   - pollInterval: The interval between samples.
            /// - Returns: The stable frame at `scale`.
            /// - Throws: ``RenderingError/unstable`` when frames still changed at the deadline,
            ///   the error of the last sample when it could not be captured, or `CancellationError`
            ///   when the task is cancelled.
            /// - Precondition: `scale` is nil or finite and positive, `timeout` is not negative, and
            ///   the other values are positive.
            @discardableResult
            public static func waitForStableRender(
                _ view: RenderableView, scale: CGFloat? = nil, timeout: Duration = .seconds(5),
                minFrames: Int = 3, requiredStableFrames: Int = 3,
                pollInterval: Duration = .seconds(1.0 / 60)
            ) async throws -> RenderedFrame {
                let sample = try await observeStableFrame(
                    timing: StableFrameTiming(
                        timeout: timeout, minFrames: minFrames,
                        requiredStableFrames: requiredStableFrames, pollInterval: pollInterval)
                ) { storage throws(RenderingError) in
                    try capture(view, scale: 1, into: &storage)
                }
                return scale == 1 ? sample : try renderedFrame(of: view, scale: scale)
            }

            /// Captures the view into `storage`, reusing its allocation when the size is unchanged.
            static func capture(
                _ view: RenderableView, scale: CGFloat?, into storage: inout RenderedFrame?
            ) throws(RenderingError) {
                precondition(scale.map { $0.isFinite && $0 > 0 } ?? true, "A render scale must be finite and positive")
                #if HOSTING_APPKIT
                    view.layoutSubtreeIfNeeded()
                    let bounds = view.bounds
                    let scale = scale ?? view.window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 1
                    guard let pixels = pixelSize(of: bounds.size, scale: scale) else {
                        throw .invalidSize(bounds.size)
                    }
                    // AppKit draws straight into the frame's buffer. Device RGB values are what
                    // AppKit writes for sRGB content, so no conversion pass is needed.
                    let drawn = RenderedFrame.fill(&storage, pixelWidth: pixels.width, pixelHeight: pixels.height) {
                        var plane = $0.baseAddress?.assumingMemoryBound(to: UInt8.self)
                        let bitmap = NSBitmapImageRep(
                            bitmapDataPlanes: &plane, pixelsWide: pixels.width, pixelsHigh: pixels.height,
                            bitsPerSample: 8, samplesPerPixel: RenderedFrame.bytesPerPixel, hasAlpha: true,
                            isPlanar: false, colorSpaceName: .deviceRGB,
                            bytesPerRow: pixels.width * RenderedFrame.bytesPerPixel,
                            bitsPerPixel: 8 * RenderedFrame.bytesPerPixel)
                        bitmap?.size = bounds.size
                        bitmap.map { view.cacheDisplay(in: bounds, to: $0) }
                        return bitmap != nil
                    }
                    guard drawn else {
                        throw .captureFailed
                    }
                #else
                    view.layoutIfNeeded()
                    let bounds = view.bounds
                    guard pixelSize(of: bounds.size, scale: scale ?? 1) != nil else {
                        throw .invalidSize(bounds.size)
                    }
                    let format = UIGraphicsImageRendererFormat.preferred()
                    // Standard range is 8-bit sRGB, the layout every frame uses.
                    format.preferredRange = .standard
                    if let scale {
                        format.scale = scale
                    }
                    var drawn = false
                    let image = UIGraphicsImageRenderer(size: bounds.size, format: format).image { _ in
                        drawn = view.drawHierarchy(in: bounds, afterScreenUpdates: true)
                    }
                    // An undrawn hierarchy still produces a valid, blank image.
                    guard drawn else {
                        throw .notDrawn
                    }
                    guard let cgImage = image.cgImage, RenderedFrame.draw(cgImage, into: &storage) else {
                        throw .captureFailed
                    }
                #endif
            }
        #endif
    }
#endif
