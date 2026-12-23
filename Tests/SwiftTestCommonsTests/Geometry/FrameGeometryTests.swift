import Foundation
import Testing
import SwiftTestCommons

#if canImport(CoreGraphics)
    import CoreGraphics
#endif

struct FrameGeometryTests {
    private let frame = CGRect(x: 0, y: 0, width: 10, height: 10)

    @Test(arguments: [
        CGRect.zero, .null, .infinite,
        CGRect(x: CGFloat.nan, y: 0, width: 10, height: 10),
        CGRect(x: 0, y: 0, width: CGFloat.infinity, height: 10),
        CGRect(x: 0, y: 0, width: 10, height: 0),
    ])
    func `empty, null, infinite, and NaN frames fail every check and have no gaps`(invalid: CGRect) {
        #expect(!FrameGeometry.isUsable(invalid))
        #expect(!FrameGeometry.contains(invalid, in: frame))
        #expect(!FrameGeometry.contains(frame, in: invalid))
        #expect(!FrameGeometry.overlaps(invalid, frame))
        #expect(!FrameGeometry.sharesRow(invalid, frame))
        #expect(!FrameGeometry.sharesRow(frame, invalid))
        #expect(!FrameGeometry.sharesColumn(invalid, frame))
        #expect(!FrameGeometry.sharesColumn(frame, invalid))
        #expect(FrameGeometry.horizontalGap(between: invalid, and: frame) == nil)
        #expect(FrameGeometry.horizontalGap(between: frame, and: invalid) == nil)
        #expect(FrameGeometry.verticalGap(between: invalid, and: frame) == nil)
        #expect(FrameGeometry.verticalGap(between: frame, and: invalid) == nil)
    }

    @Test(arguments: [CGFloat(-1), -.leastNonzeroMagnitude, .infinity, .nan])
    func `negative, infinite, and NaN tolerances never match`(tolerance: CGFloat) {
        #expect(FrameGeometry.isUsable(frame))
        #expect(!FrameGeometry.contains(frame, in: frame, tolerance: tolerance))
        #expect(!FrameGeometry.sharesRow(frame, frame, tolerance: tolerance))
        #expect(!FrameGeometry.sharesColumn(frame, frame, tolerance: tolerance))
    }

    @Test func `a zero tolerance accepts only exact matches`() {
        #expect(FrameGeometry.contains(frame, in: frame, tolerance: 0))
        #expect(FrameGeometry.sharesRow(frame, frame.offsetBy(dx: 30, dy: 0), tolerance: 0))
        #expect(!FrameGeometry.sharesRow(frame, frame.offsetBy(dx: 0, dy: 0.5), tolerance: 0))
        #expect(FrameGeometry.sharesColumn(frame, frame.offsetBy(dx: 0, dy: 30), tolerance: 0))
        #expect(!FrameGeometry.sharesColumn(frame, frame.offsetBy(dx: 0.5, dy: 0), tolerance: 0))
    }

    @Test func `an offset equal to the tolerance matches and a larger one does not`() {
        #expect(FrameGeometry.contains(frame.offsetBy(dx: 1, dy: 0), in: frame, tolerance: 1))
        #expect(!FrameGeometry.contains(frame.offsetBy(dx: 1.5, dy: 0), in: frame, tolerance: 1))
        #expect(FrameGeometry.sharesRow(frame, frame.offsetBy(dx: 0, dy: 1)))
        #expect(FrameGeometry.sharesRow(frame, frame.offsetBy(dx: 0, dy: -2), tolerance: 2))
        #expect(!FrameGeometry.sharesRow(frame, frame.offsetBy(dx: 0, dy: 1.5)))
        #expect(FrameGeometry.sharesColumn(frame, frame.offsetBy(dx: 1, dy: 0)))
        #expect(FrameGeometry.sharesColumn(frame, frame.offsetBy(dx: -2, dy: 0), tolerance: 2))
        #expect(!FrameGeometry.sharesColumn(frame, frame.offsetBy(dx: 1.5, dy: 0)))
    }

    @Test func `rows ignore horizontal distance and columns ignore vertical distance`() {
        // A row spans the horizontal axis and a column the vertical one.
        #expect(FrameGeometry.sharesRow(frame, frame.offsetBy(dx: 500, dy: 0)))
        #expect(!FrameGeometry.sharesColumn(frame, frame.offsetBy(dx: 500, dy: 0)))
        #expect(FrameGeometry.sharesColumn(frame, frame.offsetBy(dx: 0, dy: 500)))
        #expect(!FrameGeometry.sharesRow(frame, frame.offsetBy(dx: 0, dy: 500)))
    }

    @Test func `frames that only touch at an edge do not overlap`() {
        #expect(!FrameGeometry.overlaps(frame, frame.offsetBy(dx: 10, dy: 0)))
        #expect(!FrameGeometry.overlaps(frame, frame.offsetBy(dx: 0, dy: 10)))
        #expect(FrameGeometry.overlaps(frame, frame.offsetBy(dx: 9, dy: 9)))
        #expect(FrameGeometry.overlaps(frame, frame))
    }

    @Test func `gaps measure the distance between edges in either order and are never negative`() {
        let right = frame.offsetBy(dx: 15, dy: 0)
        let below = frame.offsetBy(dx: 0, dy: 15)
        #expect(FrameGeometry.horizontalGap(between: frame, and: right) == 5)
        #expect(FrameGeometry.horizontalGap(between: right, and: frame) == 5)
        #expect(FrameGeometry.horizontalGap(between: frame, and: frame.offsetBy(dx: 10, dy: 0)) == 0)
        #expect(FrameGeometry.horizontalGap(between: frame, and: frame.offsetBy(dx: 9, dy: 0)) == 0)
        #expect(FrameGeometry.verticalGap(between: frame, and: below) == 5)
        #expect(FrameGeometry.verticalGap(between: below, and: frame) == 5)
        #expect(FrameGeometry.verticalGap(between: frame, and: frame.offsetBy(dx: 0, dy: 10)) == 0)
        #expect(FrameGeometry.verticalGap(between: frame, and: frame.offsetBy(dx: 0, dy: 9)) == 0)
    }

    @Test func `a tolerance that overflows the expanded frame never contains`() {
        #expect(!FrameGeometry.contains(frame, in: frame, tolerance: .greatestFiniteMagnitude))
    }
}
