#if XCUI_AUTOMATION
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct BoundedStepsTests {
        @Test func `a condition already met needs no step`() {
            #expect(stepUntil(maxAttempts: 3, isMet: { true }, step: { Issue.record("Stepped") }))
        }

        @Test(arguments: [1, 3])
        func `the condition is checked after the last step too`(maxAttempts: Int) {
            var steps = 0
            #expect(stepUntil(maxAttempts: maxAttempts, isMet: { steps == maxAttempts }, step: { steps += 1 }))
            #expect(steps == maxAttempts)
        }

        @Test(arguments: [-1, 0, 3])
        func `an exhausted budget stops the steps`(maxAttempts: Int) {
            var steps = 0
            #expect(!stepUntil(maxAttempts: maxAttempts, isMet: { false }, step: { steps += 1 }))
            #expect(steps == max(0, maxAttempts))
        }

        @Test func `a control already in its state is not adjusted`() {
            #expect(
                adjustUntilMet(
                    budget: WaitBudget(.seconds(1)), isMet: { _ in true }, adjust: { Issue.record("Adjusted") }))
        }

        @Test func `adjusting repeats until the control settles`() {
            let clock = SteppedClock()
            var adjustments = 0
            var slices: [Duration] = []
            let met = adjustUntilMet(
                budget: WaitBudget(.milliseconds(2500), clock: { clock.now }), settle: .seconds(1),
                isMet: {
                    slices.append($0)
                    if adjustments == 3 { return true }
                    clock.advance(by: $0)
                    return false
                }, adjust: { adjustments += 1 })
            #expect(met)
            #expect(slices == [.zero, .seconds(1), .seconds(1), .milliseconds(500)])
        }

        @Test func `an exhausted adjustment budget stops after at least one try`() {
            var adjustments = 0
            #expect(!adjustUntilMet(budget: WaitBudget(.zero), isMet: { _ in false }, adjust: { adjustments += 1 }))
            #expect(adjustments == 1)
        }
    }
#endif
