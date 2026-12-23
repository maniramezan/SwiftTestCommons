#if XCUI_AUTOMATION
    import CoreGraphics
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct ScrollPositionTests {
        /// A list showing four rows of one height, the first of them `first`.
        private func list(
            first: Int, top: CGFloat = 0, identified: Bool = true, labels: [String]? = nil
        ) -> ElementNode {
            let rows = (0..<4).map { slot in
                ElementNode(
                    kind: .other, identifier: identified ? "row-\(first + slot)" : "",
                    label: labels?[slot] ?? "Row \(first + slot)",
                    frame: CGRect(x: 0, y: top + CGFloat(slot) * 50, width: 300, height: 50), children: [])
            }
            return ElementNode(
                kind: .scrollContainer, identifier: "list", frame: CGRect(x: 0, y: 0, width: 300, height: 200),
                children: rows)
        }

        @Test func `content that stays has the same position`() {
            #expect(list(first: 3).scrollPosition.isSame(as: list(first: 3).scrollPosition))
        }

        @Test func `content that moves by part of a row has another position`() {
            #expect(!list(first: 3, top: -10).scrollPosition.isSame(as: list(first: 3).scrollPosition))
        }

        @Test(arguments: [true, false])
        func `rows that move by exactly their height have another position`(identified: Bool) {
            let before = list(first: 3, identified: identified)
            let after = list(first: 5, identified: identified)
            #expect(before.frameSignature == after.frameSignature)
            #expect(!after.scrollPosition.isSame(as: before.scrollPosition))
        }

        @Test func `a label that changes in place is no movement`() {
            let before = list(first: 0, labels: ["10:00", "", "", ""])
            let after = list(first: 0, labels: ["10:01", "", "", ""])
            #expect(after.scrollPosition.isSame(as: before.scrollPosition))
        }
    }
#endif
