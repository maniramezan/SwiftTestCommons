#if XCUI_GESTURES
    import Foundation
    import SwiftTestCommons
    import Testing
    import XCTest

    @testable import SwiftTestCommonsXCUI

    struct ScrollDragTests {
        private let detail = CGRect(x: 462, y: 0, width: 494, height: 440)

        @Test func `points are relative to the container and lie in its visible region`() {
            let container = CGRect(x: 462, y: -100, width: 494, height: 1000)
            let region = CGRect(x: 462, y: 80, width: 494, height: 170)
            let drag = ScrollDrag(container: container, region: region, target: nil)
            for point in [drag.start, drag.end] {
                let absolute = CGPoint(x: point.x + container.minX, y: point.y + container.minY)
                #expect(absolute.x == region.midX)
                #expect(region.contains(absolute))
            }
            #expect(drag.start.y > drag.end.y)
        }

        @Test(arguments: [ScrollDrag.Axis.vertical, .horizontal])
        func `each drag moves the content less than one region`(axis: ScrollDrag.Axis) {
            let drag = ScrollDrag(axis: axis, container: detail, region: detail, target: nil)
            let step = axis == .vertical ? abs(drag.start.y - drag.end.y) : abs(drag.start.x - drag.end.x)
            let extent = axis == .vertical ? detail.height : detail.width
            #expect(step > extent / 2)
            #expect(step < extent * 0.7)
        }

        /// iOS 27 simulators can coast from about 275 points per second.
        @Test func `drags are too slow for the content to coast`() {
            #expect((1...250).contains(ScrollDrag.velocity.rawValue))
        }

        @Test func `a target above the region reverses the drag`() {
            let region = CGRect(x: 462, y: 100, width: 494, height: 340)
            let target = CGRect(x: 544, y: 51, width: 180, height: 24)
            let drag = ScrollDrag(container: detail, region: region, target: target)
            #expect(drag.start.y < drag.end.y)
        }

        @Test(arguments: [ReadingDirection.leftToRight, .rightToLeft])
        func `horizontal drags reveal the content after the region`(direction: ReadingDirection) {
            let drag = ScrollDrag(
                axis: .horizontal, container: detail, region: detail, target: nil, direction: direction)
            #expect(drag.start.y == drag.end.y)
            #expect(drag.start.y + detail.minY == detail.midY)
            #expect((drag.start.x > drag.end.x) == (direction == .leftToRight))
        }

        @Test func `horizontal drags move toward a known target in either reading direction`() {
            let container = CGRect(x: 100, y: 0, width: 400, height: 200)
            let left = CGRect(x: 10, y: 50, width: 40, height: 40)
            let right = CGRect(x: 600, y: 50, width: 40, height: 40)
            let towardLeft = ScrollDrag(
                axis: .horizontal, container: container, region: container, target: left, direction: .leftToRight)
            #expect(towardLeft.start.x < towardLeft.end.x)
            let towardRight = ScrollDrag(
                axis: .horizontal, container: container, region: container, target: right, direction: .rightToLeft)
            #expect(towardRight.start.x > towardRight.end.x)
        }

        @Test(arguments: [ScrollDrag.Axis.vertical, .horizontal])
        func `reversing swaps the ends of the drag`(axis: ScrollDrag.Axis) {
            let forward = ScrollDrag(axis: axis, container: detail, region: detail, target: nil)
            let back = ScrollDrag(axis: axis, container: detail, region: detail, target: nil, reversed: true)
            #expect(back.start == forward.end)
            #expect(back.end == forward.start)
        }

        @Test func `a target beyond the region decides the direction even when reversed`() {
            let container = CGRect(x: 120, y: 0, width: 282, height: 874)
            let above = CGRect(x: 237, y: -412, width: 47, height: 22)
            let below = CGRect(x: 237, y: 1200, width: 47, height: 22)
            let up = ScrollDrag(container: container, region: container, target: above, reversed: true)
            #expect(up.start.y < up.end.y)
            let down = ScrollDrag(container: container, region: container, target: below, reversed: true)
            #expect(down.start.y > down.end.y)
            let left = ScrollDrag(
                axis: .horizontal, container: container, region: container,
                target: CGRect(x: -300, y: 10, width: 40, height: 40), reversed: true)
            #expect(left.start.x < left.end.x)
        }
    }
#endif
