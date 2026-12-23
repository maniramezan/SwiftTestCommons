#if XCUI_AUTOMATION
    import SwiftTestCommons
    import XCTest

    /// One look at an element: each read crosses to the app at most once, and only when asked for.
    ///
    /// Attributes come from a single snapshot, so a condition on several of them costs one round
    /// trip and cannot see the element vanish between two reads. A snapshot of a missing element
    /// throws instead of recording a test failure, so a look never fails the test by itself.
    @MainActor
    final class ElementLook {
        private let readExists: () -> Bool
        private let readSnapshot: () -> (any XCUIElementSnapshot)?
        private let readHittable: () -> Bool
        private var knownExists: Bool?
        private var knownSnapshot: (any XCUIElementSnapshot)??
        private var knownHittable: Bool?

        init(
            exists: @escaping () -> Bool, snapshot: @escaping () -> (any XCUIElementSnapshot)?,
            isHittable: @escaping () -> Bool
        ) {
            readExists = exists
            readSnapshot = snapshot
            readHittable = isHittable
        }

        convenience init(_ element: XCUIElement) {
            self.init(
                exists: { element.exists }, snapshot: { try? element.snapshot() },
                isHittable: { element.isHittable })
        }

        /// Whether the element is in the accessibility hierarchy.
        var exists: Bool {
            if let knownExists { return knownExists }
            let exists = readExists()
            knownExists = exists
            return exists
        }

        /// The element's attributes and subtree, or nil when it is missing.
        var snapshot: (any XCUIElementSnapshot)? {
            if let knownSnapshot { return knownSnapshot }
            let snapshot = readSnapshot()
            knownSnapshot = .some(snapshot)
            return snapshot
        }

        /// Whether the element exists, has a usable frame, and is hittable.
        ///
        /// A snapshot can come back without geometry, and asking such an element, or a missing
        /// one, for hittability records a test failure instead of returning false. So the frame
        /// is read from the snapshot first, and hittability is asked only when
        /// `FrameGeometry.isUsable(_:)` accepts it.
        var isHittable: Bool {
            if let knownHittable { return knownHittable }
            let hittable = isHittableElement(frame: snapshot?.frame, isHittable: readHittable)
            knownHittable = hittable
            return hittable
        }
    }

    /// Whether an element with `frame`, nil when it is missing, is hittable. `isHittable` is asked
    /// only when `FrameGeometry.isUsable(_:)` accepts the frame.
    func isHittableElement(frame: CGRect?, isHittable: () -> Bool) -> Bool {
        guard let frame, FrameGeometry.isUsable(frame) else { return false }
        return isHittable()
    }

    /// Whether an element with `frame` lies at least partly within `viewport` and is hittable.
    ///
    /// Asking an element entirely outside the viewport for hittability records a test failure
    /// instead of returning false, so `isHittable` is asked only when the frames overlap.
    func isHittableElement(frame: CGRect?, within viewport: CGRect, isHittable: () -> Bool) -> Bool {
        guard let frame, FrameGeometry.overlaps(frame, viewport) else { return false }
        return isHittable()
    }
#endif
