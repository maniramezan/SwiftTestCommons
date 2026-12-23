import Testing
import SwiftTestCommons

struct ReadingDirectionTests {
    @Test func `both directions are listed, hash separately, and are each other's opposite`() {
        #expect(ReadingDirection.allCases == [.leftToRight, .rightToLeft])
        #expect(Set(ReadingDirection.allCases).count == 2)
        #expect(ReadingDirection.leftToRight.opposite == .rightToLeft)
        #expect(ReadingDirection.rightToLeft.opposite == .leftToRight)
    }
}
