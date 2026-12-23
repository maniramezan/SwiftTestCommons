#if XCUI_AUTOMATION
    import CoreGraphics

    /// Where a scroll container's content stands, to tell whether a gesture moved it.
    ///
    /// Frames alone cannot tell: rows of one height that move by exactly a row leave every frame as it
    /// was. The identifiers and labels in those frames change then.
    struct ScrollPosition {
        private struct Place: Equatable {
            let identifier: String
            let frame: CGRect
        }

        private let places: [Place]
        private let labels: [String]

        init(_ tree: ElementNode) {
            var places: [Place] = []
            var labels: [String] = []
            func visit(_ node: ElementNode) {
                places.append(Place(identifier: node.identifier, frame: node.frame))
                labels.append(node.label)
                node.children.forEach(visit)
            }
            visit(tree)
            self.places = places
            self.labels = labels
        }

        /// Whether the content stands where it stood at `other`.
        ///
        /// Labels can change in place, as a clock's does, so they count as movement only when more than
        /// one, and most of them, differ.
        func isSame(as other: ScrollPosition) -> Bool {
            guard places == other.places else { return false }
            let labelled = zip(labels, other.labels).filter { !$0.isEmpty || !$1.isEmpty }
            let changed = labelled.filter { $0 != $1 }.count
            return changed < 2 || changed * 2 <= labelled.count
        }
    }
#endif
