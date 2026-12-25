#if XCUI_AUTOMATION
    import CoreGraphics

    /// Why one look found an element not on screen, worded for a failure message.
    enum OffScreenReason: Equatable, CustomStringConvertible {
        /// The element's snapshot could not be read, because it is missing or matches several elements.
        case unreadableElement(error: String)
        /// The element's frame is empty or not finite.
        case noArea(CGRect)
        /// The app's snapshot could not be read.
        case unreadableApp(error: String)
        /// The element's frame does not overlap the app's.
        case outsideApp(frame: CGRect, app: CGRect)
        /// Nothing of the element's frame is left inside a container that holds it.
        case cutOff(frame: CGRect, container: CGRect)
        /// Nodes look like the element, but none has its frame.
        case frameMismatch(matches: Int, frame: CGRect)
        /// No node looks like the element, and it is not hittable either.
        case notHeld

        var description: String {
            switch self {
            case .unreadableElement(let error):
                "Its snapshot could not be read: \(error)"
            case .noArea(let frame):
                "Its frame \(text(frame)) has no area."
            case .unreadableApp(let error):
                "The app's snapshot could not be read: \(error)"
            case .outsideApp(let frame, let app):
                "Its frame \(text(frame)) lies outside the app's frame \(text(app))."
            case .cutOff(let frame, let container):
                "Its frame \(text(frame)) is cut off by a container with frame \(text(container))."
            case .frameMismatch(let matches, let frame):
                "No matching element in the app's snapshot has its frame \(text(frame)); \(matches) matched."
            case .notHeld:
                "The app's snapshot does not hold it, and it is not hittable."
            }
        }

        private func text(_ frame: CGRect) -> String {
            "(x: \(frame.origin.x), y: \(frame.origin.y), width: \(frame.size.width), height: \(frame.size.height))"
        }
    }
#endif
