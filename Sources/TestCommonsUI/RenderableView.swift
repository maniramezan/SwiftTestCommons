#if HOSTING_APPKIT
    import AppKit
    /// The platform's view type: `NSView` on macOS, and `UIView` on iOS, Mac Catalyst, tvOS, and visionOS.
    ///
    /// Tests that name this type compile on every platform that can host a view. watchOS has
    /// neither framework, so the type does not exist there.
    public typealias RenderableView = NSView
#elseif HOSTING_UIKIT
    import UIKit
    /// The platform's view type: `NSView` on macOS, and `UIView` on iOS, Mac Catalyst, tvOS, and visionOS.
    ///
    /// Tests that name this type compile on every platform that can host a view. watchOS has
    /// neither framework, so the type does not exist there.
    public typealias RenderableView = UIView
#endif
