#if XCUI_GESTURES
    import CoreGraphics

    /// Which side of the viewport a scroll brings into view.
    ///
    /// ## Topics
    ///
    /// ### Vertical content
    /// - ``below``
    /// - ``above``
    ///
    /// ### Horizontal content
    /// - ``after(_:)``
    /// - ``before(_:)``
    public enum ScrollReveal: Sendable, Equatable {
        /// Content below the viewport.
        case below
        /// Content above the viewport.
        case above
        /// Content that comes after the viewport in the given reading direction, such as a
        /// carousel's next page. It lies on the right in a left-to-right layout.
        case after(ReadingDirection)
        /// Content that comes before the viewport in the given reading direction, such as a
        /// carousel's previous page.
        case before(ReadingDirection)

        var axis: ScrollDrag.Axis {
            switch self {
            case .below, .above: .vertical
            case .after, .before: .horizontal
            }
        }

        /// The reading direction of horizontal content.
        var direction: ReadingDirection {
            switch self {
            case .below, .above: .leftToRight
            case .after(let direction), .before(let direction): direction
            }
        }

        /// Whether the content comes earlier than the viewport.
        var isBackward: Bool {
            switch self {
            case .below, .after: false
            case .above, .before: true
            }
        }

        /// Where the finger or content moves to bring this side into view, as a unit vector in screen
        /// coordinates. A scroll wheel's deltas have the same signs.
        var contentMotion: CGVector {
            switch self {
            case .below: CGVector(dx: 0, dy: -1)
            case .above: CGVector(dx: 0, dy: 1)
            case .after(.leftToRight), .before(.rightToLeft): CGVector(dx: -1, dy: 0)
            case .after(.rightToLeft), .before(.leftToRight): CGVector(dx: 1, dy: 0)
            }
        }
    }
#endif
