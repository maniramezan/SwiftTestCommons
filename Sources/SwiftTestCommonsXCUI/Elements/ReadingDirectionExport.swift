#if XCUI_AUTOMATION
    // Scroll, layout, and launch helpers take a ReadingDirection, so a UI test target that imports
    // only SwiftTestCommonsXCUI must be able to name it. A public typealias would do too, but a file that
    // imports both modules then finds two declarations, which macros such as @Test reject.
    @_exported import enum SwiftTestCommons.ReadingDirection
#endif
