#if XCUI_AUTOMATION
    import CoreGraphics
    import TestCommons
    import XCTest

    /// Asserts that one frame lies within another.
    ///
    /// Both frames must be finite and nonempty.
    /// - Parameters:
    ///   - frame: The frame that should be inside.
    ///   - container: The enclosing frame, in the same coordinate space.
    ///   - tolerance: How far `frame` may stick out on each side, in points: finite and not negative.
    ///   - name: A name for the frame, used in the failure message.
    ///   - file: The file to report a failure in. Defaults to the caller's.
    ///   - line: The line to report a failure at. Defaults to the caller's.
    public func XCTAssertContained(
        _ frame: CGRect, in container: CGRect, tolerance: CGFloat = 0,
        named name: String = "Frame", file: StaticString = #filePath, line: UInt = #line
    ) {
        guard !FrameGeometry.contains(frame, in: container, tolerance: tolerance) else { return }
        XCTFail(
            "\(name): \(frame) does not lie within \(container) (tolerance: \(tolerance)).", file: file, line: line)
    }

    /// Asserts that one element lies within another, or within the app's frame.
    ///
    /// Each frame is read from one snapshot, and a missing element fails the test.
    /// - Parameters:
    ///   - element: The element that should be inside.
    ///   - container: The enclosing element, which need not be its ancestor.
    ///   - tolerance: How far `element` may stick out on each side, in points: finite and not negative.
    ///   - name: A name for the element, used in the failure message.
    ///   - file: The file to report a failure in. Defaults to the caller's.
    ///   - line: The line to report a failure at. Defaults to the caller's.
    @MainActor
    public func XCTAssertContained(
        _ element: XCUIElement, in container: XCUIElement, tolerance: CGFloat = 0,
        named name: String = "Element", file: StaticString = #filePath, line: UInt = #line
    ) {
        guard let frames = snapshotFrames(of: [element, container], name: name, file: file, line: line) else { return }
        XCTAssertContained(frames[0], in: frames[1], tolerance: tolerance, named: name, file: file, line: line)
    }

    /// Asserts that no two frames overlap.
    ///
    /// Every frame must be finite and nonempty. Frames that only touch do not overlap. Every
    /// overlapping pair is reported in one failure.
    /// - Parameters:
    ///   - frames: The frames, in one coordinate space.
    ///   - name: A name for the group, used in the failure message.
    ///   - file: The file to report a failure in. Defaults to the caller's.
    ///   - line: The line to report a failure at. Defaults to the caller's.
    public func XCTAssertNoOverlap(
        _ frames: [CGRect],
        named name: String = "Frames", file: StaticString = #filePath, line: UInt = #line
    ) {
        guard let message = overlapFailure(frames, name: name) else { return }
        XCTFail(message, file: file, line: line)
    }

    /// Asserts that no two elements overlap.
    ///
    /// Each frame is read from one snapshot, and a missing element fails the test. The frames are then
    /// checked as the overload for frames does.
    /// - Parameters:
    ///   - elements: The elements.
    ///   - name: A name for the group, used in the failure message.
    ///   - file: The file to report a failure in. Defaults to the caller's.
    ///   - line: The line to report a failure at. Defaults to the caller's.
    @MainActor
    public func XCTAssertNoOverlap(
        _ elements: [XCUIElement],
        named name: String = "Elements", file: StaticString = #filePath, line: UInt = #line
    ) {
        guard let frames = snapshotFrames(of: elements, name: name, file: file, line: line) else { return }
        XCTAssertNoOverlap(frames, named: name, file: file, line: line)
    }

    /// Asserts that the centers of frames line up.
    ///
    /// Every frame must be finite and nonempty. Each is compared with the first, and every one out of
    /// line is reported in one failure.
    /// - Parameters:
    ///   - frames: The frames, in one coordinate space.
    ///   - alignment: Whether the frames form a column or a row.
    ///   - tolerance: How far apart two centers may be, in points: a finite, positive, exclusive limit.
    ///   - name: A name for the group, used in the failure message.
    ///   - file: The file to report a failure in. Defaults to the caller's.
    ///   - line: The line to report a failure at. Defaults to the caller's.
    public func XCTAssertAligned(
        _ frames: [CGRect], along alignment: FrameAlignment, tolerance: CGFloat = 1,
        named name: String = "Frames", file: StaticString = #filePath, line: UInt = #line
    ) {
        guard let message = alignmentFailure(frames, along: alignment, tolerance: tolerance, name: name) else { return }
        XCTFail(message, file: file, line: line)
    }

    /// Asserts that the centers of elements line up.
    ///
    /// Each frame is read from one snapshot, and a missing element fails the test. The frames are then
    /// checked as the overload for frames does.
    /// - Parameters:
    ///   - elements: The elements.
    ///   - alignment: Whether the frames form a column or a row.
    ///   - tolerance: How far apart two centers may be, in points: a finite, positive, exclusive limit.
    ///   - name: A name for the group, used in the failure message.
    ///   - file: The file to report a failure in. Defaults to the caller's.
    ///   - line: The line to report a failure at. Defaults to the caller's.
    @MainActor
    public func XCTAssertAligned(
        _ elements: [XCUIElement], along alignment: FrameAlignment, tolerance: CGFloat = 1,
        named name: String = "Elements", file: StaticString = #filePath, line: UInt = #line
    ) {
        guard let frames = snapshotFrames(of: elements, name: name, file: file, line: line) else { return }
        XCTAssertAligned(frames, along: alignment, tolerance: tolerance, named: name, file: file, line: line)
    }

    /// The message naming every overlapping pair, or unusable frame, or nil when there is none.
    func overlapFailure(_ frames: [CGRect], name: String) -> String? {
        let unusable = frames.indices.filter { !FrameGeometry.isUsable(frames[$0]) }.map {
            "item \($0) has no usable frame: \(frames[$0])"
        }
        let overlaps = frames.indices.flatMap { first in
            frames.indices.filter { $0 > first && FrameGeometry.overlaps(frames[first], frames[$0]) }.map {
                "item \(first) overlaps item \($0): \(frames[first]), \(frames[$0])"
            }
        }
        let problems = unusable + overlaps
        return problems.isEmpty ? nil : "\(name): " + problems.joined(separator: "; ")
    }

    /// The message naming every frame out of line with the first, or nil when there is none.
    func alignmentFailure(
        _ frames: [CGRect], along alignment: FrameAlignment, tolerance: CGFloat, name: String
    ) -> String? {
        guard let first = frames.first else { return nil }
        let problems = frames.indices.filter { index in
            switch alignment {
            case .column: !FrameGeometry.horizontallyAligned(first, frames[index], tolerance: tolerance)
            case .row: !FrameGeometry.verticallyAligned(first, frames[index], tolerance: tolerance)
            }
        }
        guard !problems.isEmpty else { return nil }
        let listed = problems.map { "item \($0): \(frames[$0])" }.joined(separator: "; ")
        return "\(name): not in one \(alignment) with item 0 at \(first) (tolerance: \(tolerance)): \(listed)"
    }

    /// The frame of each element, or nil after failing the test for the ones that are missing.
    @MainActor
    func snapshotFrames(
        of elements: [XCUIElement], name: String, file: StaticString, line: UInt
    ) -> [CGRect]? {
        let frames = elements.map { try? $0.snapshot().frame }
        let missing = frames.indices.filter { frames[$0] == nil }
        guard missing.isEmpty else {
            let descriptions = missing.map { "item \($0): \(elements[$0])" }.joined(separator: "; ")
            XCTFail("\(name): could not read the frame of \(descriptions)", file: file, line: line)
            return nil
        }
        return frames.compactMap { $0 }
    }
#endif
