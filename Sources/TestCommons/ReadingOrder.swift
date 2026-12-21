#if canImport(CoreGraphics)
    import CoreGraphics
#else
    import Foundation
#endif

/// Pure frame geometry for asserting that content follows its reading direction.
///
/// Everything here works on `CGRect`s, so the same check backs XCUITest, hosted-view tests, and
/// tools that read frames off a device. Frames use screen coordinates: x grows to the right.
/// Row tolerances are inclusive, as in ``FrameGeometry``.
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Comparing frames
/// - ``sharesRow(_:_:tolerance:)``
/// - ``follows(_:_:in:rowTolerance:)``
/// - ``defaultRowTolerance``
///
/// ### Checking a whole row
/// - ``firstViolation(in:direction:rowTolerance:)``
///
/// ### Selecting candidates
/// - ``firstAdjacentPair(in:successor:rowTolerance:)``
public enum ReadingOrder {
    /// Frames whose vertical centers differ by at most this many points share a row.
    public static let defaultRowTolerance: CGFloat = 1

    /// Whether `a` and `b` sit on the same row.
    ///
    /// Equivalent to ``FrameGeometry/sharesRow(_:_:tolerance:)`` with ``defaultRowTolerance``
    /// as the default. Frames must be finite and nonempty, and the tolerance finite and
    /// nonnegative. The tolerance boundary is inclusive.
    ///
    /// - Parameters:
    ///   - a: A frame in the same screen-coordinate space as `b`.
    ///   - b: The other frame to compare.
    ///   - tolerance: The inclusive maximum distance between vertical centers, in points.
    /// - Returns: Whether both frames are usable and their vertical centers are at most `tolerance` apart.
    public static func sharesRow(
        _ a: CGRect, _ b: CGRect, tolerance: CGFloat = defaultRowTolerance
    ) -> Bool {
        FrameGeometry.sharesRow(a, b, tolerance: tolerance)
    }

    /// Whether `second` comes after `first` when reading in `direction`.
    ///
    /// Returns `false` for frames on different rows, because reading order across rows is not a
    /// horizontal comparison.
    /// Equal horizontal centers never follow each other. Overlapping frames can
    /// follow each other because this checks centers rather than edge separation.
    ///
    /// - Parameters:
    ///   - second: The frame expected to occur later in the reading direction.
    ///   - first: The frame expected to occur earlier, in the same coordinate space.
    ///   - direction: The horizontal direction to check.
    ///   - rowTolerance: The inclusive vertical-center tolerance, in points.
    /// - Returns: Whether the frames share a row and `second` advances from `first` in `direction`.
    public static func follows(
        _ second: CGRect, _ first: CGRect, in direction: ReadingDirection,
        rowTolerance: CGFloat = defaultRowTolerance
    ) -> Bool {
        guard sharesRow(first, second, tolerance: rowTolerance) else {
            return false
        }
        switch direction {
        case .leftToRight: return second.midX > first.midX
        case .rightToLeft: return second.midX < first.midX
        }
    }

    /// The first pair of consecutive keys, in ascending order, whose frames share a row.
    ///
    /// Used to pick two neighbouring cells of a grid (for example consecutive cell indexes)
    /// without knowing where a row wraps.
    /// Successors that do not advance the key are skipped.
    /// Missing successors, invalid frames, and row breaks are also skipped.
    /// This chooses a candidate pair; it does not validate its horizontal order.
    ///
    /// - Parameters:
    ///   - frames: Frames indexed by sortable keys, all in the same coordinate space.
    ///   - successor: Computes the next logical key. It must handle every supplied key,
    ///     including the terminal key, without overflow or other failures. Returning
    ///     the same key for a terminal value safely skips it.
    ///   - rowTolerance: The inclusive vertical-center tolerance, in points.
    /// - Returns: The first matching pair of frames in key order, or `nil` if none matches.
    public static func firstAdjacentPair<Key: Comparable & Hashable>(
        in frames: [Key: CGRect], successor: (Key) -> Key,
        rowTolerance: CGFloat = defaultRowTolerance
    ) -> (first: CGRect, second: CGRect)? {
        for key in frames.keys.sorted() {
            let next = successor(key)
            guard next > key, let first = frames[key], let second = frames[next],
                sharesRow(first, second, tolerance: rowTolerance)
            else {
                continue
            }
            return (first, second)
        }
        return nil
    }

    /// The index of the first frame that does not follow its predecessor in `direction`.
    ///
    /// Checks a whole row in one call, such as the items of a toolbar or the cells of a grid
    /// row, in their logical order. Each frame must share a row with the previous one and advance
    /// strictly in `direction`. Fewer than two frames have no violation.
    ///
    /// - Parameters:
    ///   - frames: Frames in logical order, all in the same coordinate space.
    ///   - direction: The horizontal direction to check.
    ///   - rowTolerance: The inclusive vertical-center tolerance, in points.
    /// - Returns: The index of the first offending frame (never zero), or `nil` when ordered.
    public static func firstViolation(
        in frames: [CGRect], direction: ReadingDirection, rowTolerance: CGFloat = defaultRowTolerance
    ) -> Int? {
        frames.indices.dropFirst().first { index in
            !follows(frames[index], frames[index - 1], in: direction, rowTolerance: rowTolerance)
        }
    }
}
