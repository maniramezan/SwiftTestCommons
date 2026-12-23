#if XCUI_AUTOMATION
    import CoreGraphics
    import XCTest

    @testable import SwiftTestCommonsXCUI

    // XCTest rather than Swift Testing: Swift Testing downgrades XCTest assertion failures to warnings,
    // so only XCTExpectFailure can observe these assertions failing.
    final class ReadingOrderAssertionsTests: XCTestCase {
        private let left = CGRect(x: 0, y: 0, width: 40, height: 40)
        private let middle = CGRect(x: 50, y: 0, width: 40, height: 40)
        private let right = CGRect(x: 100, y: 0, width: 40, height: 40)

        func testOrderedRowsRecordNoFailure() {
            XCTAssertReadingOrder([left, middle, right], direction: .leftToRight)
            XCTAssertReadingOrder([right, middle, left], direction: .rightToLeft, named: "Toolbar")
            XCTAssertReadingOrder([left], direction: .leftToRight)
        }

        func testViolationsNameTheItemTheDirectionAndTheGroup() {
            XCTExpectFailure {
                XCTAssertReadingOrder([left, right, middle], direction: .leftToRight, named: "Toolbar")
            } issueMatcher: { issue in
                issue.compactDescription.contains("Toolbar: item 2 does not follow item 1 left to right")
            }
            XCTExpectFailure {
                XCTAssertReadingOrder([left, middle], direction: .rightToLeft)
            } issueMatcher: { issue in
                issue.compactDescription.contains("Frames: item 1 does not follow item 0 right to left")
            }
        }

        func testDifferentRowsReportTheTolerance() {
            XCTExpectFailure {
                XCTAssertReadingOrder([left, middle.offsetBy(dx: 0, dy: 5)], direction: .leftToRight, rowTolerance: 2)
            } issueMatcher: { issue in
                issue.compactDescription.contains("on one row (tolerance: 2.0)")
            }
        }

        func testInvalidFramesFail() {
            XCTExpectFailure { XCTAssertReadingOrder([.zero, middle], direction: .leftToRight) }
        }
    }
#endif
