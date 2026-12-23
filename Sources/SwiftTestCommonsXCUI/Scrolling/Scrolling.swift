#if XCUI_GESTURES
    import SwiftTestCommons
    import XCTest

    extension XCUIElement {
        /// Scrolls until `target` is hittable, without failing the test.
        ///
        /// The target is checked before each gesture and after the last. Call this on the scroll
        /// container that holds the target. With ``ScrollGesture/drag`` the receiver can also be an
        /// ancestor, or the application: each drag is made in the smallest scroll view, table, or
        /// collection holding the target's accessibility identifier, which must be unique and not
        /// empty. A target not in the hierarchy yet, as in a lazy list, has no known container, so
        /// call this on the container itself then.
        ///
        /// Drags go toward the target once its frame is known, whatever `reveal` says, and turn back
        /// when the content stops moving at its end. Swipes and wheel steps always go toward `reveal`.
        ///
        /// Available on every platform except tvOS, where the remote moves focus instead.
        /// - Parameters:
        ///   - reveal: Where to look first.
        ///   - target: The element to reveal.
        ///   - maxAttempts: The most gestures to make. Zero or less only checks the target.
        ///   - gesture: How to move the content.
        ///   - app: The application showing this element, for its windows, keyboard, and
        ///     bars. Pass it when the app was launched by bundle identifier; `nil` uses `XCUIApplication()`.
        /// - Returns: Whether the target is hittable.
        public func scroll(
            revealing reveal: ScrollReveal, until target: XCUIElement, maxAttempts: Int,
            by gesture: ScrollGesture = .drag, in app: XCUIApplication? = nil
        ) -> Bool {
            do {
                try bringIntoView(target, revealing: reveal, maxAttempts: maxAttempts, by: gesture, in: app)
                return true
            } catch {
                return false
            }
        }

        /// Scrolls until `target` is hittable, failing the test when it is not.
        ///
        /// It scrolls as ``scroll(revealing:until:maxAttempts:by:in:)`` does. The failure message says
        /// how many gestures were made, why there were no more, and the frames of the container, its
        /// window, the keyboard, and the bars.
        ///
        /// Available on every platform except tvOS, where the remote moves focus instead.
        /// - Parameters:
        ///   - target: The element to reveal.
        ///   - reveal: Where to look first.
        ///   - maxAttempts: The most gestures to make. Zero or less only checks the target.
        ///   - gesture: How to move the content.
        ///   - app: The application showing this element, for its windows, keyboard, and
        ///     bars. Pass it when the app was launched by bundle identifier; `nil` uses `XCUIApplication()`.
        ///   - name: A name for the target, used in the failure message.
        ///   - file: The file to report a failure in. Defaults to the caller's.
        ///   - line: The line to report a failure at. Defaults to the caller's.
        /// - Returns: Whether the target is hittable. A false result has already failed the test.
        @discardableResult
        public func scrollToHittable(
            _ target: XCUIElement, revealing reveal: ScrollReveal, maxAttempts: Int,
            by gesture: ScrollGesture = .drag, in app: XCUIApplication? = nil,
            named name: String = "Element", file: StaticString = #filePath, line: UInt = #line
        ) -> Bool {
            do {
                try bringIntoView(target, revealing: reveal, maxAttempts: maxAttempts, by: gesture, in: app)
                return true
            } catch {
                XCTFail("\(error.message(for: name))\n\(target.debugDescription)", file: file, line: line)
                return false
            }
        }

        /// Drags this scroll container to one of its ends, without failing the test.
        ///
        /// These drags are fast and the content coasts after them, because nothing on the way matters.
        /// The end is reached when two drags in a row move nothing, or the last one allowed does.
        /// Content that loads more as it scrolls may never reach it.
        ///
        /// Available on every platform except tvOS, where the remote moves focus instead.
        /// - Parameters:
        ///   - edge: The end to scroll to, such as ``ScrollReveal/above`` for the top.
        ///   - maxAttempts: The most drags to make.
        ///   - app: The application showing this element, for its windows, keyboard, and
        ///     bars. Pass it when the app was launched by bundle identifier; `nil` uses `XCUIApplication()`.
        /// - Returns: Whether the end was reached.
        public func scrollToEdge(_ edge: ScrollReveal, maxAttempts: Int, in app: XCUIApplication? = nil) -> Bool {
            var reader = ScrollViewportReader(of: app ?? XCUIApplication())
            var progress = ScrollProgress()
            for _ in 0..<max(0, maxAttempts) {
                guard let tree = (try? snapshot()).map(ElementNode.init) else { continue }
                progress.record(tree.scrollPosition)
                if progress.hasReachedEnd() { return true }
                let viewport = reader.viewport(around: tree.frame)
                guard let region = viewport.visibleRegion(of: tree.frame, along: edge.axis) else { return false }
                let drag = ScrollDrag(
                    axis: edge.axis, container: tree.frame, region: region, target: nil, direction: edge.direction,
                    reversed: edge.isBackward)
                perform(drag, container: tree.frame, origin: tree.frame, velocity: .fast)
            }
            // The last drag allowed has no drag after it to agree with, so one unmoved look is enough.
            guard let last = try? snapshot() else { return false }
            progress.record(ElementNode(last).scrollPosition)
            return progress.unmovedDrags > 0
        }

        /// Pulls this scroll container down and releases it, as to refresh its content.
        ///
        /// Scroll to the top first, with ``scrollToEdge(_:maxAttempts:in:)``. This does not know
        /// whether anything refreshed; wait for the change it should bring.
        ///
        /// Available on iOS, iPadOS, Mac Catalyst, visionOS, and watchOS.
        /// - Parameter app: The application showing this element, for its windows, keyboard, and
        ///   bars. Pass it when the app was launched by bundle identifier; `nil` uses `XCUIApplication()`.
        /// - Returns: Whether the container was visible to pull.
        @available(macOS, unavailable, message: "macOS has no pull to refresh.")
        public func pullToRefresh(in app: XCUIApplication? = nil) -> Bool {
            var reader = ScrollViewportReader(of: app ?? XCUIApplication())
            guard let container = try? snapshot().frame,
                let region = reader.viewport(around: container).visibleRegion(of: container, along: .vertical)
            else { return false }
            let drag = ScrollDrag(container: container, region: region, target: nil, reversed: true)
            perform(
                drag, container: container, origin: container, velocity: .default,
                holdDuration: ScrollDrag.refreshHoldDuration)
            return true
        }

        /// Scrolls until `target` is hittable, or throws why it is not.
        private func bringIntoView(
            _ target: XCUIElement, revealing reveal: ScrollReveal, maxAttempts: Int, by gesture: ScrollGesture,
            in app: XCUIApplication?
        ) throws(ScrollFailure) {
            switch gesture {
            case .drag:
                try dragUntilHittable(target, revealing: reveal, maxAttempts: maxAttempts, in: app)
            case .swipe(let velocity):
                try stepUntilHittable(target, maxAttempts: maxAttempts) { _ in
                    self.swipe(revealing: reveal, velocity: velocity)
                }
            #if os(macOS) || os(iOS)
                case .wheel:
                    try stepUntilHittable(target, maxAttempts: maxAttempts) { container in
                        let delta = wheelDelta(revealing: reveal, viewport: container)
                        self.scroll(byDeltaX: delta.dx, deltaY: delta.dy)
                    }
            #endif
            }
        }

        /// Checks `target` against this element's frame and repeats `step`. The frame is read once,
        /// and again only while it is unusable.
        private func stepUntilHittable(
            _ target: XCUIElement, maxAttempts: Int, step: (_ container: CGRect) -> Void
        ) throws(ScrollFailure) {
            var failure = ScrollFailure(maxAttempts: maxAttempts)
            var container = CGRect.null
            let isHittable = stepUntil(maxAttempts: maxAttempts) {
                if !FrameGeometry.isUsable(container) {
                    do {
                        container = try self.snapshot().frame
                        failure.container = container
                        failure.snapshotError = nil
                    } catch {
                        failure.snapshotError = error.localizedDescription
                    }
                }
                return target.isSafelyHittable(within: container)
            } step: {
                step(container)
                failure.gestures += 1
            }
            if !isHittable { throw failure }
        }

        private func swipe(revealing reveal: ScrollReveal, velocity: XCUIGestureVelocity) {
            switch SwipeDirection(revealing: reveal) {
            case .up: swipeUp(velocity: velocity)
            case .down: swipeDown(velocity: velocity)
            case .left: swipeLeft(velocity: velocity)
            case .right: swipeRight(velocity: velocity)
            }
        }

        private func dragUntilHittable(
            _ target: XCUIElement, revealing reveal: ScrollReveal, maxAttempts: Int, in app: XCUIApplication?
        ) throws(ScrollFailure) {
            var reader = ScrollViewportReader(of: app ?? XCUIApplication())
            var failure = ScrollFailure(maxAttempts: maxAttempts)
            var origin = CGRect.null
            var identifier = ""
            var progress = ScrollProgress()
            var reversed = reveal.isBackward
            for _ in 0..<max(0, maxAttempts) {
                // One snapshot of the receiver gives the containers, the target's frame, and whether
                // the last drag moved anything.
                let tree: ElementNode
                do {
                    tree = ElementNode(try snapshot())
                } catch {
                    failure.snapshotError = error.localizedDescription
                    continue
                }
                origin = tree.frame
                var targetFrame = tree.frame(of: identifier)
                if targetFrame == nil, target.exists, let found = try? target.snapshot() {
                    identifier = found.identifier
                    targetFrame = found.frame
                }
                let owner = tree.owningScrollContainer(of: identifier)
                let container = owner?.container ?? origin
                failure.container = container
                let window = reader.window(showing: container) ?? origin
                if isHittableElement(frame: targetFrame, within: window, isHittable: { target.isHittable }) { return }
                // At the end of the content, drag back instead.
                progress.record(tree.scrollPosition)
                if progress.hasReachedEnd() { reversed.toggle() }
                failure.viewport = reader.viewport(around: container)
                guard let region = failure.viewport.visibleRegion(of: container, along: reveal.axis) else {
                    failure.reason = .noVisibleRegion
                    throw failure
                }
                let drag = ScrollDrag(
                    axis: reveal.axis, container: container, region: region, target: owner?.target,
                    direction: reveal.direction, reversed: reversed)
                perform(drag, container: container, origin: origin)
                failure.gestures += 1
            }
            let window = reader.window(showing: failure.container ?? origin)
            if !target.isSafelyHittable(within: window) { throw failure }
        }

        /// Performs a drag planned in `container`, from coordinates based on this element's `origin`.
        private func perform(
            _ drag: ScrollDrag, container: CGRect, origin: CGRect, velocity: XCUIGestureVelocity = ScrollDrag.velocity,
            holdDuration: TimeInterval = ScrollDrag.holdDuration
        ) {
            let offset = CGVector(dx: container.minX - origin.minX, dy: container.minY - origin.minY)
            let base = coordinate(withNormalizedOffset: .zero)
            base.withOffset(CGVector(dx: offset.dx + drag.start.x, dy: offset.dy + drag.start.y)).press(
                forDuration: ScrollDrag.pressDuration,
                thenDragTo: base.withOffset(CGVector(dx: offset.dx + drag.end.x, dy: offset.dy + drag.end.y)),
                withVelocity: velocity, thenHoldForDuration: holdDuration)
        }
    }

    /// The scroll wheel deltas that move the content most of a viewport toward `reveal`.
    func wheelDelta(revealing reveal: ScrollReveal, viewport: CGRect) -> CGVector {
        let motion = reveal.contentMotion
        return CGVector(
            dx: motion.dx * viewport.width * ScrollDrag.stepFraction,
            dy: motion.dy * viewport.height * ScrollDrag.stepFraction)
    }
#endif
