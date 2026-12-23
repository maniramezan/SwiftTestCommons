import Testing
import SwiftTestCommons

struct ReadingDirectionTests {
    @Test func directionsEnumerateHashAndReverse() {
        #expect(ReadingDirection.allCases == [.leftToRight, .rightToLeft])
        #expect(Set(ReadingDirection.allCases).count == 2)
        #expect(ReadingDirection.leftToRight.opposite == .rightToLeft)
        #expect(ReadingDirection.rightToLeft.opposite == .leftToRight)
    }
}
