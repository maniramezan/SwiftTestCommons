#if canImport(SwiftUI)
    import CoreGraphics
    import Synchronization

    /// Holds the most recently reported frames outside the view hierarchy.
    ///
    /// SwiftUI delivers preference changes through a sendable closure, so access is locked rather
    /// than tied to the main actor.
    final class ReportedFrameStore: Sendable {
        private let storage = Mutex<[ReportedFrameID: CGRect]>([:])

        /// The current frames, keyed by the identifiers that the views were given.
        var frames: [AnyHashable: CGRect] {
            storage.withLock { frames in
                Dictionary(uniqueKeysWithValues: frames.map { ($0.key.base, $0.value) })
            }
        }

        func replace(with frames: [ReportedFrameID: CGRect]) {
            storage.withLock { $0 = frames }
        }
    }
#endif
