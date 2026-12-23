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
        func eachSideHasAnAxisAndASwipe(
            reveal: ScrollReveal, axis: ScrollDrag.Axis, isBackward: Bool, swipe: SwipeDirection
        ) {
            #expect(reveal.axis == axis)
            #expect(reveal.isBackward == isBackward)
            #expect(SwipeDirection(revealing: reveal) == swipe)
        }

        @Test func horizontalSidesKeepTheirReadingDirection() {
            #expect(ScrollReveal.after(.rightToLeft).direction == .rightToLeft)
            #expect(ScrollReveal.before(.rightToLeft).direction == .rightToLeft)
            #expect(ScrollReveal.below.direction == .leftToRight)
        }

        @Test(arguments: [
            ScrollReveal.below, .above, .after(.leftToRight), .after(.rightToLeft), .before(.leftToRight),
            .before(.rightToLeft),
        ])
        func dragsAndSwipesMoveTheContentTheSameWay(reveal: ScrollReveal) throws {
            let frame = CGRect(x: 0, y: 0, width: 400, height: 800)
            let drag = try #require(
                ScrollDrag(
                    axis: reveal.axis, container: frame, window: frame, keyboard: nil, target: nil,
                    direction: reveal.direction, reversed: reveal.isBackward))
            let motion = reveal.contentMotion
            #expect((drag.end.x - drag.start.x).sign == motion.dx.sign || motion.dx == 0)
            #expect((drag.end.y - drag.start.y).sign == motion.dy.sign || motion.dy == 0)
        }

        @Test func wheelStepsCoverMostOfTheViewport() {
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
