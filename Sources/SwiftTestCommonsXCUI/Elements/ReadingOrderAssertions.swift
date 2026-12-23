#if XCUI_AUTOMATION
    import CoreGraphics
    import SwiftTestCommons
    import XCTest

    /// Asserts that frames on one row run in a reading direction, in logical order.
    ///
    /// Each frame must be finite and nonempty, share a row with the one before it, and have its
    /// horizontal center strictly further along in `direction`. Overlap is allowed. The first frame
    /// that does not follow is reported with its predecessor.
    /// - Parameters:
    ///   - frames: The frames in logical order, in one coordinate space.
    ///   - direction: The reading direction to check.
    ///   - rowTolerance: How far apart the vertical centers of neighbors on one row may be, in points:
    ///     a finite, positive, exclusive limit.
    ///   - name: A name for the group, used in the failure message.
    ///   - file: The file to report a failure in. Defaults to the caller's.
    ///   - line: The line to report a failure at. Defaults to the caller's.
    public func XCTAssertReadingOrder(
        _ frames: [CGRect], direction: ReadingDirection,
        rowTolerance: CGFloat = ReadingOrder.defaultRowTolerance,
        named name: String = "Frames", file: StaticString = #filePath, line: UInt = #line
    ) {
        guard
            let message = readingOrderFailure(frames, direction: direction, rowTolerance: rowTolerance, name: name)
        else { return }
        XCTFail(message, file: file, line: line)
    }

    /// Asserts that elements on one row run in a reading direction, in logical order.
    ///
    /// Each frame is read from one snapshot, and a missing element fails the test. The frames are then
    /// checked as the overload for frames does.
    /// - Parameters:
    ///   - elements: The elements in logical order.
    ///   - direction: The reading direction to check.
    ///   - rowTolerance: How far apart the vertical centers of neighbors on one row may be, in points:
    ///     a finite, positive, exclusive limit.
    ///   - name: A name for the group, used in the failure message.
    ///   - file: The file to report a failure in. Defaults to the caller's.
    ///   - line: The line to report a failure at. Defaults to the caller's.
    @MainActor
    public func XCTAssertReadingOrder(
        _ elements: [XCUIElement], direction: ReadingDirection,
        rowTolerance: CGFloat = ReadingOrder.defaultRowTolerance,
        named name: String = "Elements", file: StaticString = #filePath, line: UInt = #line
    ) {
        guard let frames = snapshotFrames(of: elements, name: name, file: file, line: line) else { return }
        XCTAssertReadingOrder(
            frames, direction: direction, rowTolerance: rowTolerance, named: name, file: file, line: line)
    }

    /// The message for the first frame that does not follow its predecessor, or nil when all do.
    func readingOrderFailure(
        _ frames: [CGRect], direction: ReadingDirection, rowTolerance: CGFloat, name: String
    ) -> String? {
        ReadingOrder.firstViolation(in: frames, direction: direction, rowTolerance: rowTolerance).map { index in
            let run = direction == .rightToLeft ? "right to left" : "left to right"
            return
                "\(name): item \(index) does not follow item \(index - 1) \(run) on one row (tolerance: \(rowTolerance)); item \(index - 1): \(frames[index - 1]), item \(index): \(frames[index])"
        }
    }
#endif
