#if XCUI_GESTURES
    /// Judges from the content's position before each drag whether the scroll has reached its end.
    ///
    /// One drag that moves nothing is no proof: a busy device can drop a whole gesture. Two in a row
    /// mean the end.
    struct ScrollProgress {
        private var previous: ScrollPosition?
        private(set) var unmovedDrags = 0

        /// Records the position before the next drag, or after the last.
        mutating func record(_ position: ScrollPosition) {
            unmovedDrags = previous.map { position.isSame(as: $0) } == true ? unmovedDrags + 1 : 0
            previous = position
        }

        /// Whether the content is at its end. After a true answer, counting starts again, for drags the
        /// other way.
        mutating func hasReachedEnd() -> Bool {
            guard unmovedDrags >= 2 else { return false }
            unmovedDrags = 0
            return true
        }
    }
#endif
