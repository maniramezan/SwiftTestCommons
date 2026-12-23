#if XCUI_AUTOMATION
    import CoreGraphics
    import XCTest

    @testable import SwiftTestCommonsXCUI

    // XCTest rather than Swift Testing: Swift Testing downgrades XCTest assertion failures to warnings,
    // so only XCTExpectFailure can observe these assertions failing.
    final class LayoutAssertionsTests: XCTestCase {
        private let card = CGRect(x: 0, y: 0, width: 100, height: 100)

        func testContainment() {
            XCTAssertContained(CGRect(x: 10, y: 10, width: 20, height: 20), in: card)
            XCTAssertContained(CGRect(x: -1, y: 0, width: 20, height: 20), in: card, tolerance: 2)
            XCTExpectFailure {
                XCTAssertContained(CGRect(x: 90, y: 0, width: 20, height: 20), in: card, named: "Badge")
            } issueMatcher: { issue in
                issue.compactDescription.contains("Badge: ") && issue.compactDescription.contains("does not lie within")
            }
        }

        func testOverlapsNameEveryPair() {
            let below = card.offsetBy(dx: 0, dy: 100)
            XCTAssertNoOverlap([card, below])
            XCTExpectFailure {
                XCTAssertNoOverlap(
                    [card, card.offsetBy(dx: 50, dy: 0), below.offsetBy(dx: 60, dy: -10)], named: "Cards")
            } issueMatcher: { issue in
                issue.compactDescription.contains("Cards: item 0 overlaps item 1")
                    && issue.compactDescription.contains("item 1 overlaps item 2")
            }
        }

        func testUnusableFramesFailTheOverlapCheck() {
            XCTExpectFailure {
                XCTAssertNoOverlap([card, .zero])
            } issueMatcher: { issue in
                issue.compactDescription.contains("item 1 has no usable frame")
            }
        }

        func testAlignment() {
            let wide = CGRect(x: -50, y: 200, width: 200, height: 40)
            XCTAssertAligned([card, wide], along: .column)
            XCTAssertAligned([CGRect](), along: .row)
            XCTAssertAligned([card, card.offsetBy(dx: 300, dy: 3)], along: .row, tolerance: 4)
            XCTExpectFailure {
                XCTAssertAligned([card, wide], along: .row, named: "Labels")
            } issueMatcher: { issue in
                issue.compactDescription.contains("Labels: not in one row with item 0")
                    && issue.compactDescription.contains("item 1: ")
            }
        }

        func testOneUnusableFrameIsNeverAligned() {
            XCTExpectFailure { XCTAssertAligned([.null], along: .column) }
        }
    }
#endif
