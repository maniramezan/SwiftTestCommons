/// The direction text and content flow along the horizontal axis.
///
/// Available on every platform the package supports, including Linux.
///
/// ## Topics
///
/// ### Horizontal directions
/// - ``leftToRight``
/// - ``rightToLeft``
///
/// ### Reversing a direction
/// - ``opposite``
public enum ReadingDirection: Sendable, Hashable, CaseIterable {
    /// Content advances toward increasing horizontal coordinates.
    case leftToRight
    /// Content advances toward decreasing horizontal coordinates.
    case rightToLeft

    /// The other horizontal direction.
    public var opposite: ReadingDirection {
        switch self {
        case .leftToRight: .rightToLeft
        case .rightToLeft: .leftToRight
        }
    }
}
