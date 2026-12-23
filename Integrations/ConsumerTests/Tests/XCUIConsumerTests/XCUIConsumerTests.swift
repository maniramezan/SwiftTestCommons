import SwiftTestCommonsXCUI
import Testing

struct XCUIConsumerTests {
    @Test func `a target that links only SwiftTestCommonsXCUI can match text and name a reading direction`() {
        #expect(TextMatch.contains("Paid").matches("Paid today"))
        #expect(!TextMatch.contains("Paid").matches("Pending"))
        #expect(ScrollReveal.after(.rightToLeft) != .after(ReadingDirection.leftToRight))
    }
}
