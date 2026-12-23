#if canImport(SwiftUI)
    import CoreGraphics

    /// Why a render, capture, wait, or comparison produced no result.
    ///
    /// Every throwing API in this product throws this type, so a test can tell a closed host
    /// from a missing host application or an image that could not be decoded.
    ///
    /// ## Topics
    ///
    /// ### Hosting failures
    /// - ``closed``
    /// - ``notDrawn``
    /// - ``invalidSize(_:)``
    /// - ``captureFailed``
    ///
    /// ### Waiting failures
    /// - ``unstable``
    /// - ``cancelled``
    ///
    /// ### Image failures
    /// - ``encodingFailed``
    /// - ``decodingFailed``
    /// - ``sizeMismatch(first:second:)``
    ///
    /// ### Describing an error
    /// - ``description``
    public enum RenderingError: Error, Equatable, Sendable, CustomStringConvertible {
        /// The ``HostedView`` was closed before the operation.
        case closed
        /// The platform did not draw the view hierarchy.
        ///
        /// On UIKit platforms this is the result in a test bundle without a host application,
        /// where SwiftUI never builds a hosted hierarchy. Render offscreen with
        /// ``ViewRendering/renderedFrame(rendering:size:scale:appearance:)`` there instead.
        case notDrawn
        /// The view measured or reported a size, in points, that is empty or not finite.
        case invalidSize(CGSize)
        /// The platform could not create or fill the bitmap for the capture.
        case captureFailed
        /// Consecutive frames kept changing until the timeout, as an animated view's do.
        case unstable
        /// The task was cancelled while an asynchronous wait was suspended.
        case cancelled
        /// The pixels could not be encoded as an image.
        case encodingFailed
        /// The bytes are not an image that ImageIO can decode.
        case decodingFailed
        /// Two images cannot be compared because their pixel sizes differ.
        case sizeMismatch(first: CGSize, second: CGSize)

        /// A sentence that names the cause and, where there is one, the usual fix.
        public var description: String {
            switch self {
            case .closed:
                "The hosted view is closed."
            case .notDrawn:
                "The platform did not draw the view hierarchy. On UIKit platforms a hosted render needs a test "
                    + "target with a host application; render offscreen with ViewRendering otherwise."
            case .invalidSize(let size):
                "The view's size of \(size.width) x \(size.height) points is empty or not finite."
            case .captureFailed:
                "The platform could not create or fill the bitmap for the capture."
            case .unstable:
                "Consecutive rendered frames kept changing until the timeout."
            case .cancelled:
                "The task was cancelled while waiting for a stable render."
            case .encodingFailed:
                "The pixels could not be encoded as an image."
            case .decodingFailed:
                "The bytes are not an image that ImageIO can decode."
            case .sizeMismatch(let first, let second):
                "The images differ in pixel size: \(Int(first.width)) x \(Int(first.height)) and "
                    + "\(Int(second.width)) x \(Int(second.height))."
            }
        }
    }
#endif
