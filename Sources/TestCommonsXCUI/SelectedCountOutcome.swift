#if os(macOS) || os(iOS) || os(tvOS) || os(visionOS)
    import Foundation

    /// The result of comparing the selected candidates against an expected count.
    ///
    /// This holds the comparison and failure wording of ``waitForSelectedCount(_:expected:named:timeout:file:line:)``
    /// so they can be tested without a running app. Counts are taken as reported: elements are
    /// never merged, filtered, or de-duplicated.
    enum SelectedCountOutcome: Equatable {
        /// The candidate query matched no elements, so there is nothing to count.
        case noCandidates
        /// The number of selected candidates equals the expected count.
        case matched
        /// Candidates exist, but the number selected differs from the expected count.
        case mismatch(selected: Int, expected: Int)

        /// Matches elements that report themselves selected.
        ///
        /// Elements that do not exist never match, so a missing element is not counted as unselected.
        static var selectedPredicate: NSPredicate { NSPredicate(format: "exists == true AND isSelected == true") }

        /// Matches a candidate query that holds at least one element.
        static var nonEmptyPredicate: NSPredicate { NSPredicate(format: "count > 0") }

        /// Compares counts read from the candidate query and from its selected subset.
        ///
        /// No candidates is never a match, even when zero selected elements are expected, so an
        /// assertion that nothing is selected cannot pass on a screen that has not loaded.
        /// - Parameters:
        ///   - candidateCount: The number of elements the candidate query matched.
        ///   - selectedCount: The number of those elements that are selected.
        ///   - expected: The number of selected candidates the test requires.
        /// - Returns: The outcome of the comparison.
        static func evaluate(candidateCount: Int, selectedCount: Int, expected: Int) -> Self {
            guard candidateCount > 0 else { return .noCandidates }
            return selectedCount == expected ? .matched : .mismatch(selected: selectedCount, expected: expected)
        }

        /// The failure text for an outcome, or `nil` when the outcome is a match.
        /// - Parameters:
        ///   - name: The logical name of the candidate query.
        ///   - candidateCount: The number of candidates found when the wait ended.
        /// - Returns: A message naming the query and what was found, or `nil` for ``matched``.
        func failureMessage(named name: String, candidateCount: Int) -> String? {
            switch self {
            case .matched:
                nil
            case .noCandidates:
                "\(name) matched no elements before the timeout, so no selected count can be taken."
            case .mismatch(let selected, let expected):
                "\(name): expected \(expected) selected, found \(selected) of \(candidateCount) candidates after the timeout."
            }
        }
    }
#endif
