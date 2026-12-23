#if XCUI_AUTOMATION
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct SoleMatchTests {
        @Test func `no match and one match are told apart`() {
            guard case .none = SoleMatch(in: [1, 2], where: { $0 > 5 }) else {
                Issue.record("Expected no match")
                return
            }
            guard case .one(2) = SoleMatch(in: [1, 2, 0], where: { $0 == 2 }) else {
                Issue.record("Expected the one match")
                return
            }
        }

        @Test func `looking stops at the second match`() {
            var asked: [Int] = []
            let match = SoleMatch(in: [1, 2, 3, 4]) {
                asked.append($0)
                return $0 != 2
            }
            guard case .several = match else {
                Issue.record("Expected several matches")
                return
            }
            #expect(asked == [1, 2, 3])
        }
    }
#endif
