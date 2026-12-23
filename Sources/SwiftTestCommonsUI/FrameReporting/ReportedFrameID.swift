#if canImport(SwiftUI)
    /// A type-erased identifier for a reported frame.
    ///
    /// `AnyHashable` drops the `Sendable` conformance of what it wraps. The initializer accepts
    /// only sendable identifiers and the wrapped value never changes, which makes this safe to share.
    struct ReportedFrameID: Hashable, @unchecked Sendable {
        let base: AnyHashable

        init(_ id: some Hashable & Sendable) {
            base = AnyHashable(id)
        }
    }
#endif
