#if XCUI_GESTURES
    import CoreGraphics
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct ScrollRevealTests {
        @Test(arguments: [
            (ScrollReveal.below, ScrollDrag.Axis.vertical, false, SwipeDirection.up),
            (.above, .vertical, true, .down),
            (.after(.leftToRight), .horizontal, false, .left),
            (.after(.rightToLeft), .horizontal, false, .right),
            (.before(.leftToRight), .horizontal, true, .right),
            (.before(.rightToLeft), .horizontal, true, .left),
        ])
        func `each side to reveal has an axis and a swipe`(
            reveal: ScrollReveal, axis: ScrollDrag.Axis, isBackward: Bool, swipe: SwipeDirection
        ) {
            #expect(reveal.axis == axis)
            #expect(reveal.isBackward == isBackward)
            #expect(SwipeDirection(revealing: reveal) == swipe)
        }

        @Test func `horizontal sides keep their reading direction`() {
            #expect(ScrollReveal.after(.rightToLeft).direction == .rightToLeft)
            #expect(ScrollReveal.before(.rightToLeft).direction == .rightToLeft)
            #expect(ScrollReveal.below.direction == .leftToRight)
        }

        @Test(arguments: [
            ScrollReveal.below, .above, .after(.leftToRight), .after(.rightToLeft), .before(.leftToRight),
            .before(.rightToLeft),
        ])
        func `drags and swipes move the content the same way`(reveal: ScrollReveal) {
            let frame = CGRect(x: 0, y: 0, width: 400, height: 800)
            let drag = ScrollDrag(
                axis: reveal.axis, container: frame, region: frame, target: nil, direction: reveal.direction,
                reversed: reveal.isBackward)
            let motion = reveal.contentMotion
            #expect((drag.end.x - drag.start.x).sign == motion.dx.sign || motion.dx == 0)
            #expect((drag.end.y - drag.start.y).sign == motion.dy.sign || motion.dy == 0)
        }

        @Test func `wheel steps cover most of the viewport`() {
            let viewport = CGRect(x: 0, y: 0, width: 400, height: 800)
            let below = wheelDelta(revealing: .below, viewport: viewport)
            #expect(below.dx == 0)
            #expect(abs(below.dy + 520) < 0.001)
            let after = wheelDelta(revealing: .after(.leftToRight), viewport: viewport)
            #expect(abs(after.dx + 260) < 0.001)
            #expect(after.dy == 0)
        }
    }
#endif
