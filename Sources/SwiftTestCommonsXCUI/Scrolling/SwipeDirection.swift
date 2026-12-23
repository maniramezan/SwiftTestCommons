#if XCUI_GESTURES
    /// The way a finger swipes.
    enum SwipeDirection: Equatable {
        case up
        case down
        case left
        case right

        /// The swipe that brings `reveal` into view: the finger moves the way the content does.
        init(revealing reveal: ScrollReveal) {
            let motion = reveal.contentMotion
            if motion.dy != 0 {
                self = motion.dy < 0 ? .up : .down
            } else {
                self = motion.dx < 0 ? .left : .right
            }
        }
    }
#endif
