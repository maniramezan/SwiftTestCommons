#if XCUI_AUTOMATION
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct SelectedCountOutcomeTests {
        @Test(arguments: [0, 1, 3])
        func `no candidates never match, and their selection is not counted`(expected: Int) {
            let outcome = SelectedCountOutcome.evaluate(
                candidates: 0,
                selected: {
                    Issue.record("Counted a selection without candidates")
                    return 0
                }, expected: expected)
            #expect(outcome == .noCandidates)
        }

        @Test func `matching counts pass`() {
            #expect(SelectedCountOutcome.evaluate(candidates: 31, selected: { 0 }, expected: 0) == .matched)
            #expect(SelectedCountOutcome.evaluate(candidates: 5, selected: { 2 }, expected: 2) == .matched)
        }

        @Test func `differing counts report every number`() {
            #expect(
                SelectedCountOutcome.evaluate(candidates: 4, selected: { 1 }, expected: 2)
                    == .mismatch(selected: 1, candidates: 4, expected: 2))
        }

        @Test func `messages name the query and what was found`() throws {
            #expect(SelectedCountOutcome.matched.failureMessage(named: "Tabs", timeout: .seconds(5)) == nil)
            let none = try #require(
                SelectedCountOutcome.noCandidates.failureMessage(named: "Tabs", timeout: .seconds(5)))
            #expect(none.contains("Tabs matched no elements"))
            let mismatch = SelectedCountOutcome.mismatch(selected: 1, candidates: 31, expected: 0)
            #expect(
                mismatch.failureMessage(named: "Tabs", timeout: .seconds(5))
                    == "Tabs: expected 0 selected within 5.0 seconds, found 1 of 31 elements.")
        }
    }
#endif
