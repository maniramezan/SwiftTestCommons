#if XCUI_AUTOMATION
    import Foundation

    extension Duration {
        /// This duration in seconds, for XCTest's `TimeInterval` parameters.
        var timeInterval: TimeInterval { self / .seconds(1) }
    }
#endif
