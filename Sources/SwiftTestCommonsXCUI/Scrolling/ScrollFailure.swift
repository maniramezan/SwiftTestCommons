#if XCUI_GESTURES
    import CoreGraphics

    /// Why a scroll ended before its target was hittable, with the frames it last worked with.
    struct ScrollFailure: Error, Equatable {
        enum Reason: Equatable {
            /// Every attempt was spent, some of them without a gesture if the container could not be read.
            case attemptsExhausted
            /// Bars, the keyboard, or the window's edges leave no room for a drag.
            case noVisibleRegion
        }

        var reason = Reason.attemptsExhausted
        let maxAttempts: Int
        /// The gestures made, which are fewer than the attempts when the container could not be read.
        var gestures = 0
        /// The last error from reading the container.
        var snapshotError: String?
        /// The frame of the scroll container, once it was read.
        var container: CGRect?
        var viewport = ScrollViewport()

        init(maxAttempts: Int) {
            self.maxAttempts = max(0, maxAttempts)
        }

        /// A failure message for the target called `name`.
        func message(for name: String) -> String {
            var sentences = ["\(name) was not hittable after \(gestures) of \(maxAttempts) allowed scroll gestures."]
            switch reason {
            case .attemptsExhausted:
                if let snapshotError {
                    sentences.append("The scroll container could not be read: \(snapshotError)")
                }
            case .noVisibleRegion:
                sentences.append(
                    "The scroll container has no visible region at least \(Int(ScrollViewport.minRegionLength)) points long to drag in."
                )
            }
            if let container {
                sentences.append(
                    "Container \(container), window \(describe(viewport.window)), keyboard \(describe(viewport.keyboard)), bars \(viewport.bars)."
                )
            }
            return sentences.joined(separator: " ")
        }

        private func describe(_ frame: CGRect?) -> String {
            frame.map { "\($0)" } ?? "none"
        }
    }
#endif
