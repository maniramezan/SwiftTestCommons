#if XCUI_GESTURES
    import CoreGraphics
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct ScrollProgressTests {
        private func position(_ offset: CGFloat) -> ScrollPosition {
            let frame = CGRect(x: 0, y: -offset, width: 100, height: 50)
            return ElementNode(kind: .other, identifier: "row", frame: frame, children: []).scrollPosition
        }

        /// Records each offset and returns whether the end was reached there.
        private func ends(at offsets: [CGFloat]) -> [Bool] {
            var progress = ScrollProgress()
            return offsets.map { offset in
                progress.record(position(offset))
                return progress.hasReachedEnd()
            }
        }

        @Test func `moving content has not reached its end`() {
            #expect(ends(at: [0, 10, 20, 30]) == [false, false, false, false])
        }

        @Test func `one dropped drag is not the end`() {
            #expect(ends(at: [0, 10, 10, 20, 20, 30]) == [false, false, false, false, false, false])
        }

        @Test func `two drags in a row that move nothing are the end`() {
            #expect(ends(at: [0, 10, 10, 10]) == [false, false, false, true])
        }

        @Test func `counting starts again after the end`() {
            #expect(ends(at: [0, 0, 0, 0, 0]) == [false, false, true, false, true])
        }
    }
#endif
