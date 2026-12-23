#if XCUI_AUTOMATION
    import CoreGraphics
    import XCTest

    /// The frames of the elements of `query`, each read from one snapshot, skipping any that left.
    @MainActor
    func snapshotFrames(of query: XCUIElementQuery) -> [CGRect] {
        query.allElementsBoundByIndex.compactMap { try? $0.snapshot().frame }
    }
#endif
