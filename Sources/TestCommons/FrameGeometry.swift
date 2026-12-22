#if canImport(CoreGraphics)
    import CoreGraphics
#else
    import Foundation
#endif

/// Pure geometry checks for measured layout tests and device drivers.
///
/// All frames must use one coordinate space. Invalid and empty frames never match, so
/// geometry that could not be measured is never read as a passing layout check.
/// Every tolerance is inclusive: a difference equal to the tolerance matches, and a
/// tolerance of zero demands an exact match. Negative and nonfinite tolerances never match.
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Validating frames
/// - ``isUsable(_:)``
///
/// ### Containment and overlap
/// - ``contains(_:in:tolerance:)``
/// - ``overlaps(_:_:)``
///
/// ### Gaps
/// - ``horizontalGap(between:and:)``
/// - ``verticalGap(between:and:)``
///
/// ### Rows and columns
/// - ``sharesRow(_:_:tolerance:)``
/// - ``sharesColumn(_:_:tolerance:)``
public enum FrameGeometry {
    /// Checks whether a frame is finite, nonempty, and has finite centers.
    /// - Parameter frame: The frame to validate.
    /// - Returns: Whether the frame can be used in layout comparisons.
    public static func isUsable(_ frame: CGRect) -> Bool {
        !frame.isEmpty && !frame.isNull && !frame.isInfinite
            && frame.origin.x.isFinite && frame.origin.y.isFinite
            && frame.width.isFinite && frame.height.isFinite
            && frame.midX.isFinite && frame.midY.isFinite
    }

    /// Checks containment, allowing an explicit outward margin around the container.
    /// - Parameters:
    ///   - child: The frame that should be contained.
    ///   - container: The enclosing frame.
    ///   - tolerance: The finite, nonnegative outward margin in points. The margin is inclusive.
    /// - Returns: Whether valid frames satisfy containment within the margin.
    public static func contains(_ child: CGRect, in container: CGRect, tolerance: CGFloat = 0) -> Bool {
        guard isUsable(child), isUsable(container), isUsable(tolerance: tolerance) else {
            return false
        }
        let expanded = container.insetBy(dx: -tolerance, dy: -tolerance)
        return isUsable(expanded) && expanded.contains(child)
    }

    /// Checks whether two valid frames intersect with positive area.
    /// - Parameters:
    ///   - first: The first frame.
    ///   - second: The other frame in the same coordinate space.
    /// - Returns: Whether the intersection is nonempty; touching edges do not overlap.
    public static func overlaps(_ first: CGRect, _ second: CGRect) -> Bool {
        isUsable(first) && isUsable(second) && !first.intersection(second).isEmpty
    }

    /// Checks whether two frames sit on the same row: their vertical centers match.
    ///
    /// Frames in one row can be far apart horizontally; only their vertical centers are compared.
    /// - Parameters:
    ///   - first: The first frame.
    ///   - second: The other frame in the same coordinate space.
    ///   - tolerance: The finite, nonnegative, inclusive maximum distance between vertical
    ///     centers, in points.
    /// - Returns: Whether valid frames have vertical centers at most `tolerance` apart.
    public static func sharesRow(_ first: CGRect, _ second: CGRect, tolerance: CGFloat = 1) -> Bool {
        guard isUsable(first), isUsable(second), isUsable(tolerance: tolerance) else {
            return false
        }
        return abs(first.midY - second.midY) <= tolerance
    }

    /// Checks whether two frames sit in the same column: their horizontal centers match.
    ///
    /// Frames in one column can be far apart vertically; only their horizontal centers are compared.
    /// - Parameters:
    ///   - first: The first frame.
    ///   - second: The other frame in the same coordinate space.
    ///   - tolerance: The finite, nonnegative, inclusive maximum distance between horizontal
    ///     centers, in points.
    /// - Returns: Whether valid frames have horizontal centers at most `tolerance` apart.
    public static func sharesColumn(_ first: CGRect, _ second: CGRect, tolerance: CGFloat = 1) -> Bool {
        guard isUsable(first), isUsable(second), isUsable(tolerance: tolerance) else {
            return false
        }
        return abs(first.midX - second.midX) <= tolerance
    }

    /// Returns the horizontal edge separation of two valid frames, regardless of direction.
    /// - Parameters:
    ///   - first: The first frame.
    ///   - second: The other frame in the same coordinate space.
    /// - Returns: A nonnegative gap, zero for overlapping horizontal spans, or nil for invalid frames.
    public static func horizontalGap(between first: CGRect, and second: CGRect) -> CGFloat? {
        guard isUsable(first), isUsable(second) else {
            return nil
        }
        return max(0, max(first.minX, second.minX) - min(first.maxX, second.maxX))
    }

    /// Returns the vertical edge separation of two valid frames, regardless of direction.
    /// - Parameters:
    ///   - first: The first frame.
    ///   - second: The other frame in the same coordinate space.
    /// - Returns: A nonnegative gap, zero for overlapping vertical spans, or nil for invalid frames.
    public static func verticalGap(between first: CGRect, and second: CGRect) -> CGFloat? {
        guard isUsable(first), isUsable(second) else {
            return nil
        }
        return max(0, max(first.minY, second.minY) - min(first.maxY, second.maxY))
    }

    /// Whether a tolerance is finite and nonnegative.
    private static func isUsable(tolerance: CGFloat) -> Bool {
        tolerance.isFinite && tolerance >= 0
    }
}
