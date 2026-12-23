#if canImport(CoreGraphics)
    import CoreGraphics
#else
    import Foundation
#endif
import Testing

import SwiftTestCommons

@Suite("ReadingOrder")
struct ReadingOrderTests {
    private let left = CGRect(x: 0, y: 100, width: 40, height: 40)
    private let right = CGRect(x: 50, y: 100, width: 40, height: 40)
    private let below = CGRect(x: 50, y: 160, width: 40, height: 40)

    @Test func `a frame to the right follows in left-to-right but not in right-to-left`() {
        #expect(ReadingOrder.follows(right, left, in: .leftToRight))
        #expect(!ReadingOrder.follows(right, left, in: .rightToLeft))
    }

    @Test func `a frame to the left follows in right-to-left but not in left-to-right`() {
        #expect(ReadingOrder.follows(left, right, in: .rightToLeft))
        #expect(!ReadingOrder.follows(left, right, in: .leftToRight))
    }

    @Test func `frames on different rows never follow each other`() {
        #expect(!ReadingOrder.follows(below, left, in: .leftToRight))
        #expect(!ReadingOrder.follows(below, left, in: .rightToLeft))
    }

    @Test func `a larger row tolerance accepts a frame that is slightly lower`() {
        let nudged = right.offsetBy(dx: 0, dy: 3)
        #expect(!ReadingOrder.follows(nudged, left, in: .leftToRight))
        #expect(ReadingOrder.follows(nudged, left, in: .leftToRight, rowTolerance: 5))
    }

    @Test func `the first adjacent pair skips a row break`() throws {
        // 1 ends a row; 2 and 3 are the first adjacent pair on the next row.
        let frames: [Int: CGRect] = [
            1: CGRect(x: 0, y: 0, width: 10, height: 10),
            2: CGRect(x: 20, y: 20, width: 10, height: 10),
            3: CGRect(x: 0, y: 20, width: 10, height: 10),
            4: CGRect(x: 20, y: 20, width: 10, height: 10),
        ]
        let pair = try #require(ReadingOrder.firstAdjacentPair(in: frames) { $0 + 1 })
        #expect(pair.first == frames[2])
        #expect(pair.second == frames[3])
    }

    @Test func `no adjacent pair is found when every neighbour wraps to a new row`() {
        let frames: [Int: CGRect] = [
            1: CGRect(x: 0, y: 0, width: 10, height: 10),
            2: CGRect(x: 0, y: 20, width: 10, height: 10),
        ]
        #expect(ReadingOrder.firstAdjacentPair(in: frames) { $0 + 1 } == nil)
    }

    @Test func `rows compare vertical centers rather than top edges`() {
        let taller = CGRect(x: 50, y: 90, width: 20, height: 60)
        #expect(ReadingOrder.follows(taller, left, in: .leftToRight))
        let sameTop = CGRect(x: 50, y: 100, width: 20, height: 60)
        #expect(!ReadingOrder.follows(sameTop, left, in: .leftToRight))
    }

    @Test func `a vertical offset equal to the row tolerance still shares the row`() {
        let shifted = right.offsetBy(dx: 0, dy: 1)
        #expect(ReadingOrder.follows(shifted, left, in: .leftToRight))
        #expect(ReadingOrder.follows(shifted, left, in: .leftToRight, rowTolerance: 0.99) == false)
        #expect(ReadingOrder.defaultRowTolerance == 1)
    }

    @Test func `a zero row tolerance matches only identical vertical centers`() {
        #expect(ReadingOrder.follows(right, left, in: .leftToRight, rowTolerance: 0))
        let nudged = right.offsetBy(dx: 0, dy: 0.25)
        #expect(!ReadingOrder.follows(nudged, left, in: .leftToRight, rowTolerance: 0))
    }

    @Test(arguments: [CGFloat(-1), .infinity, .nan])
    func `negative, infinite, and NaN row tolerances never match`(tolerance: CGFloat) {
        #expect(ReadingOrder.follows(right, left, in: .leftToRight, rowTolerance: tolerance) == false)
    }

    @Test(arguments: [
        CGRect.zero, .null, .infinite,
        CGRect(x: CGFloat.nan, y: 100, width: 40, height: 40),
        CGRect(x: 50, y: 100, width: CGFloat.infinity, height: 40),
        CGRect(x: 50, y: 100, width: 40, height: 0),
    ])
    func `empty, null, infinite, and NaN frames never follow or precede another`(frame: CGRect) {
        #expect(ReadingOrder.follows(frame, left, in: .leftToRight) == false)
        #expect(ReadingOrder.follows(left, frame, in: .rightToLeft) == false)
    }

    @Test(arguments: [ReadingDirection.leftToRight, .rightToLeft])
    func `frames with equal horizontal centers do not follow each other`(direction: ReadingDirection) {
        let narrower = CGRect(x: 10, y: 100, width: 20, height: 40)
        #expect(ReadingOrder.follows(narrower, left, in: direction) == false)
        #expect(ReadingOrder.follows(left, left, in: direction) == false)
    }

    @Test func `a missing successor is not replaced by the next key in sorted order`() {
        let frames = [1: left, 3: right]
        #expect(ReadingOrder.firstAdjacentPair(in: frames) { $0 + 1 } == nil)
        #expect(ReadingOrder.firstAdjacentPair(in: [Int: CGRect]()) { $0 + 1 } == nil)
        #expect(ReadingOrder.firstAdjacentPair(in: [1: left]) { $0 + 1 } == nil)
    }

    @Test func `the first adjacent pair skips unusable frames`() throws {
        let pair = try #require(
            ReadingOrder.firstAdjacentPair(in: [1: .zero, 2: left, 3: right]) { $0 + 1 })
        #expect(pair.first == left)
        #expect(pair.second == right)
    }

    @Test func `string keys work with a custom successor and row tolerance`() throws {
        let shifted = right.offsetBy(dx: 0, dy: 2)
        let frames = ["a": left, "b": shifted]
        #expect(ReadingOrder.firstAdjacentPair(in: frames, successor: { _ in "b" }) == nil)
        let pair = try #require(
            ReadingOrder.firstAdjacentPair(
                in: frames, successor: { $0 == "a" ? "b" : "c" }, rowTolerance: 3))
        #expect(pair.first == left)
        #expect(pair.second == shifted)
    }

    @Test(arguments: [ReadingDirection.leftToRight, .rightToLeft])
    func `the first violation is the index of the first frame out of order or on another row`(
        direction: ReadingDirection
    ) {
        let cells = (0..<4).map { CGRect(x: CGFloat($0) * 50, y: 0, width: 40, height: 40) }
        let ordered = direction == .leftToRight ? cells : cells.reversed()
        #expect(ReadingOrder.firstViolation(in: ordered, direction: direction) == nil)
        #expect(ReadingOrder.firstViolation(in: [ordered[0]], direction: direction) == nil)
        #expect(ReadingOrder.firstViolation(in: [], direction: direction) == nil)
        var swapped = ordered
        swapped.swapAt(1, 2)
        #expect(ReadingOrder.firstViolation(in: swapped, direction: direction) == 2)
        var wrapped = ordered
        wrapped[3] = wrapped[3].offsetBy(dx: 0, dy: 60)
        #expect(ReadingOrder.firstViolation(in: wrapped, direction: direction) == 3)
    }
}
