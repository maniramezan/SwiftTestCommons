#if XCUI_AUTOMATION
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct WaitBudgetTests {
        @Test func `the remainder shrinks and never goes negative`() {
            let clock = SteppedClock()
            let budget = WaitBudget(.seconds(5), clock: { clock.now })
            #expect(budget.remaining == .seconds(5))
            clock.advance(by: .milliseconds(1500))
            #expect(budget.remaining == .milliseconds(3500))
            clock.advance(by: .seconds(10))
            #expect(budget.remaining == .zero)
        }

        @Test func `a negative timeout has nothing left`() {
            #expect(WaitBudget(.seconds(-1)).remaining == .zero)
        }
    }
#endif
