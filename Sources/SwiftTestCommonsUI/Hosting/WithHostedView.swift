#if HOSTING
    import SwiftUI

    /// Hosts a view for the duration of `body`, then closes the window, even when `body` throws.
    ///
    /// Available where ``HostedView`` is: every Apple platform except watchOS.
    /// - Parameters:
    ///   - content: The view to render, including any required environment values.
    ///   - size: The render size in points.
    ///   - visible: Whether to show the window; lazy content may require visibility.
    ///   - scale: The pixels-per-point factor for renders, or nil for the display's scale.
    ///   - appearance: Overrides such as dark mode or right-to-left layout.
    ///   - body: Work that renders or inspects the hosted view.
    /// - Returns: The value returned by `body`.
    /// - Throws: Any error thrown by `body`.
    /// - Precondition: `size` is finite and positive, and `scale` is nil or finite and positive.
    @MainActor
    public func withHostedView<Content: View, Output, Failure: Error>(
        _ content: Content, size: CGSize, visible: Bool = true, scale: CGFloat? = nil,
        appearance: RenderAppearance = RenderAppearance(),
        _ body: @MainActor (HostedView<Content>) throws(Failure) -> Output
    ) throws(Failure) -> Output {
        let hosted = HostedView(content, size: size, visible: visible, scale: scale, appearance: appearance)
        defer { hosted.close() }
        return try body(hosted)
    }

    /// Hosts a view while an asynchronous `body` runs, then closes the window, even when `body` throws.
    ///
    /// Available where ``HostedView`` is: every Apple platform except watchOS. Swift picks this
    /// overload in an `async` context, where the call needs `await`.
    /// - Parameters:
    ///   - content: The view to render, including any required environment values.
    ///   - size: The render size in points.
    ///   - visible: Whether to show the window; lazy content may require visibility.
    ///   - scale: The pixels-per-point factor for renders, or nil for the display's scale.
    ///   - appearance: Overrides such as dark mode or right-to-left layout.
    ///   - body: Work that renders or inspects the hosted view and may suspend.
    /// - Returns: The value returned by `body`.
    /// - Throws: Any error thrown by `body`.
    /// - Precondition: `size` is finite and positive, and `scale` is nil or finite and positive.
    @MainActor
    public func withHostedView<Content: View, Output, Failure: Error>(
        _ content: Content, size: CGSize, visible: Bool = true, scale: CGFloat? = nil,
        appearance: RenderAppearance = RenderAppearance(),
        _ body: @MainActor (HostedView<Content>) async throws(Failure) -> Output
    ) async throws(Failure) -> Output {
        let hosted = HostedView(content, size: size, visible: visible, scale: scale, appearance: appearance)
        defer { hosted.close() }
        return try await body(hosted)
    }

    /// Hosts a view at its ideal height for a fixed width while `body` runs, then closes the window.
    ///
    /// Available where ``HostedView`` is: every Apple platform except watchOS.
    /// - Parameters:
    ///   - content: The view to render, including any required environment values.
    ///   - width: The width in points.
    ///   - visible: Whether to show the window; lazy content may require visibility.
    ///   - scale: The pixels-per-point factor for renders, or nil for the display's scale.
    ///   - appearance: Overrides applied while measuring and rendering.
    ///   - body: Work that renders or inspects the hosted view.
    /// - Returns: The value returned by `body`.
    /// - Throws: ``RenderingError/invalidSize(_:)`` when the content cannot be measured, or any
    ///   error thrown by `body`.
    /// - Precondition: `width` is finite and positive, and `scale` is nil or finite and positive.
    @MainActor
    public func withHostedView<Content: View, Output>(
        _ content: Content, fittingWidth width: CGFloat, visible: Bool = true, scale: CGFloat? = nil,
        appearance: RenderAppearance = RenderAppearance(), _ body: @MainActor (HostedView<Content>) throws -> Output
    ) throws -> Output {
        let hosted = try HostedView(
            content, fittingWidth: width, visible: visible, scale: scale, appearance: appearance)
        defer { hosted.close() }
        return try body(hosted)
    }

    /// Hosts a view at its ideal height for a fixed width while an asynchronous `body` runs, then
    /// closes the window.
    ///
    /// Available where ``HostedView`` is: every Apple platform except watchOS. Swift picks this
    /// overload in an `async` context, where the call needs `await`.
    /// - Parameters:
    ///   - content: The view to render, including any required environment values.
    ///   - width: The width in points.
    ///   - visible: Whether to show the window; lazy content may require visibility.
    ///   - scale: The pixels-per-point factor for renders, or nil for the display's scale.
    ///   - appearance: Overrides applied while measuring and rendering.
    ///   - body: Work that renders or inspects the hosted view and may suspend.
    /// - Returns: The value returned by `body`.
    /// - Throws: ``RenderingError/invalidSize(_:)`` when the content cannot be measured, or any
    ///   error thrown by `body`.
    /// - Precondition: `width` is finite and positive, and `scale` is nil or finite and positive.
    @MainActor
    public func withHostedView<Content: View, Output>(
        _ content: Content, fittingWidth width: CGFloat, visible: Bool = true, scale: CGFloat? = nil,
        appearance: RenderAppearance = RenderAppearance(),
        _ body: @MainActor (HostedView<Content>) async throws -> Output
    ) async throws -> Output {
        let hosted = try HostedView(
            content, fittingWidth: width, visible: visible, scale: scale, appearance: appearance)
        defer { hosted.close() }
        return try await body(hosted)
    }
#endif
