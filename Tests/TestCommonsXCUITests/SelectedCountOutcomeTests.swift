#if os(macOS) || os(iOS) || os(tvOS) || os(visionOS)
    import Foundation
    import Testing

    @testable import TestCommonsXCUI

    struct SelectedCountOutcomeTests {
        @Test(arguments: [0, 1, 3])
        func noCandidatesNeverMatchesEvenWhenZeroIsExpected(expected: Int) {
            #expect(
                SelectedCountOutcome.evaluate(candidateCount: 0, selectedCount: 0, expected: expected)
                    == .noCandidates)
        }

        @Test func matchingCountsPass() {
            #expect(SelectedCountOutcome.evaluate(candidateCount: 31, selectedCount: 0, expected: 0) == .matched)
            #expect(SelectedCountOutcome.evaluate(candidateCount: 5, selectedCount: 2, expected: 2) == .matched)
        }

        @Test func differingCountsReportBothNumbers() {
            #expect(
                SelectedCountOutcome.evaluate(candidateCount: 31, selectedCount: 1, expected: 0)
                    == .mismatch(selected: 1, expected: 0))
            #expect(
                SelectedCountOutcome.evaluate(candidateCount: 4, selectedCount: 0, expected: 2)
                    == .mismatch(selected: 0, expected: 2))
        }

        @Test func duplicateReportsAreNotMerged() {
            #expect(
                SelectedCountOutcome.evaluate(candidateCount: 2, selectedCount: 2, expected: 1)
                    == .mismatch(selected: 2, expected: 1))
        }

        @Test func matchHasNoFailureMessage() {
            #expect(SelectedCountOutcome.matched.failureMessage(named: "grid", candidateCount: 3) == nil)
        }

        @Test func noCandidatesMessageNamesTheQuery() throws {
            let message = try #require(
                SelectedCountOutcome.noCandidates.failureMessage(named: "grid", candidateCount: 0))
            #expect(message.contains("grid"))
            #expect(message.contains("no elements"))
        }

        @Test func mismatchMessageStatesExpectedFoundAndCandidates() throws {
            let message = try #require(
                SelectedCountOutcome.mismatch(selected: 1, expected: 0).failureMessage(
                    named: "grid", candidateCount: 31))
            #expect(message == "grid: expected 0 selected, found 1 of 31 candidates after the timeout.")
        }

        @Test(arguments: [true, false], [true, false])
        func selectedPredicateRequiresExistenceAndSelection(exists: Bool, selected: Bool) {
            let attributes: NSDictionary = ["exists": exists, "isSelected": selected]
            #expect(SelectedCountOutcome.selectedPredicate.evaluate(with: attributes) == (exists && selected))
        }

        @Test func nonEmptyPredicateRequiresAtLeastOneMatch() {
            #expect(!SelectedCountOutcome.nonEmptyPredicate.evaluate(with: ["count": 0] as NSDictionary))
            #expect(SelectedCountOutcome.nonEmptyPredicate.evaluate(with: ["count": 1] as NSDictionary))
        }
    }
#endif
