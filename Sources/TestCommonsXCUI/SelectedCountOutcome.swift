#if XCUI_AUTOMATION
    /// The result of comparing the selected candidates of a query with an expected count.
    enum SelectedCountOutcome: Equatable {
        /// The candidate query matched no elements, so there is nothing to count.
        case noCandidates
        /// The number of selected candidates equals the expected count.
        case matched
        /// Candidates exist, but the number selected differs from the expected count.
        case mismatch(selected: Int, candidates: Int, expected: Int)

        /// Compares the counts. `selected` is asked only when there are candidates.
        ///
        /// No candidates is never a match, even when zero selected elements are expected, so an
        /// assertion that nothing is selected cannot pass on a screen that has not loaded.
        static func evaluate(candidates: Int, selected: () -> Int, expected: Int) -> Self {
            guard candidates > 0 else { return .noCandidates }
            let selected = selected()
            return selected == expected
                ? .matched : .mismatch(selected: selected, candidates: candidates, expected: expected)
        }

        /// The failure text, or `nil` for a match.
        func failureMessage(named name: String, timeout: Duration) -> String? {
            switch self {
            case .matched:
                nil
            case .noCandidates:
                "\(name) matched no elements within \(timeout), so there is no selection to count."
            case .mismatch(let selected, let candidates, let expected):
                "\(name): expected \(expected) selected within \(timeout), found \(selected) of \(candidates) elements."
            }
        }
    }
#endif
