#if XCUI_AUTOMATION
    /// Which centers `XCTAssertAligned` compares.
    ///
    /// ## Topics
    ///
    /// ### Alignments
    /// - ``column``
    /// - ``row``
    public enum FrameAlignment: Sendable, Equatable {
        /// Frames in one column: their horizontal centers match.
        case column
        /// Frames in one row: their vertical centers match.
        case row
    }
#endif
