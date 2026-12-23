#if canImport(SwiftUI)
    import CoreGraphics
    import Testing
    import SwiftTestCommonsUI

    struct RenderingErrorTests {
        private static let allCases: [RenderingError] = [
            .closed, .notDrawn, .invalidSize(CGSize(width: 10, height: 0)), .captureFailed, .unstable,
            .encodingFailed, .decodingFailed,
            .sizeMismatch(first: CGSize(width: 10, height: 20), second: CGSize(width: 30, height: 40)),
        ]

        @Test func `every error has its own description that ends with a period`() {
            let descriptions = Self.allCases.map(\.description)
            #expect(Set(descriptions).count == Self.allCases.count)
            #expect(descriptions.allSatisfy { $0.hasSuffix(".") })
        }

        @Test func `size errors include the sizes in their description`() {
            #expect(RenderingError.invalidSize(CGSize(width: 10, height: 0)).description.contains("10.0 x 0.0"))
            let mismatch = RenderingError.sizeMismatch(
                first: CGSize(width: 10, height: 20), second: CGSize(width: 30, height: 40))
            #expect(mismatch.description.contains("10 x 20 and 30 x 40"))
        }

        @Test func `errors are equal only when their case and sizes match`() {
            #expect(RenderingError.invalidSize(.zero) != .invalidSize(CGSize(width: 1, height: 0)))
            #expect(RenderingError.closed == .closed)
            #expect(RenderingError.closed != .notDrawn)
        }
    }
#endif
