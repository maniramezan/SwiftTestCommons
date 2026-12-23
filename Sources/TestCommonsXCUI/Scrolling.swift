#if XCUI_GESTURES
    import TestCommons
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
        ///   - app: The application showing this element, for its window, keyboard, and navigation
        ///     bars. Pass it when the app was launched by bundle identifier; `nil` uses `XCUIApplication()`.
        /// - Returns: Whether the target is hittable.
        @discardableResult
        public func scroll(
            revealing reveal: ScrollReveal, until target: XCUIElement, maxAttempts: Int,
            by gesture: ScrollGesture = .drag, in app: XCUIApplication? = nil
        ) -> Bool {
            scrollCountingGestures(revealing: reveal, until: target, maxAttempts: maxAttempts, by: gesture, in: app)
                .isHittable
        }

        /// Scrolls as ``scroll(revealing:until:maxAttempts:by:in:)`` does, and counts the gestures made.
        private func scrollCountingGestures(
            revealing reveal: ScrollReveal, until target: XCUIElement, maxAttempts: Int, by gesture: ScrollGesture,
            in app: XCUIApplication?
        ) -> (isHittable: Bool, gestures: Int) {
            var gestures = 0
            switch gesture {
            case .drag:
                return dragUntilHittable(target, revealing: reveal, maxAttempts: maxAttempts, in: app)
            case .swipe(let velocity):
                let isHittable = stepUntilHittable(target, maxAttempts: maxAttempts) { _ in
                    self.swipe(revealing: reveal, velocity: velocity)
                    gestures += 1
                }
                return (isHittable, gestures)
            #if os(macOS) || os(iOS)
                case .wheel:
                    let isHittable = stepUntilHittable(target, maxAttempts: maxAttempts) { viewport in
                        let delta = wheelDelta(revealing: reveal, viewport: viewport)
                        self.scroll(byDeltaX: delta.dx, deltaY: delta.dy)
                        gestures += 1
                    }
                    return (isHittable, gestures)
            #endif
            }
        }

        /// Scrolls until `target` is hittable, failing the test when it is not.
        ///
        /// It scrolls as ``scroll(revealing:until:maxAttempts:by:in:)`` does.
        ///
        /// Available on every platform except tvOS, where the remote moves focus instead.
        /// - Parameters:
        ///   - target: The element to reveal.
        ///   - reveal: Where to look first.
        ///   - maxAttempts: The most gestures to make. Zero or less only checks the target.
        ///   - gesture: How to move the content.
        ///   - app: The application showing this element, for its window, keyboard, and navigation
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
            let (isHittable, gestures) = scrollCountingGestures(
                revealing: reveal, until: target, maxAttempts: maxAttempts, by: gesture, in: app)
            if isHittable { return true }
            XCTFail(
                scrollFailureMessage(name: name, gestures: gestures, maxAttempts: maxAttempts)
                    + "\n\(target.debugDescription)",
                file: file, line: line)
            return false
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
        ///   - app: The application showing this element, for its window, keyboard, and navigation
        ///     bars. Pass it when the app was launched by bundle identifier; `nil` uses `XCUIApplication()`.
        /// - Returns: Whether the end was reached.
        @discardableResult
        public func scrollToEdge(_ edge: ScrollReveal, maxAttempts: Int, in app: XCUIApplication? = nil) -> Bool {
            var viewport = ScrollViewport(of: app ?? XCUIApplication())
            var progress = ScrollProgress()
            for _ in 0..<max(0, maxAttempts) {
                guard let tree = (try? snapshot()).map(ElementNode.init) else { continue }
                progress.record(tree.scrollPosition)
                if progress.hasReachedEnd() { return true }
                viewport.refresh()
                guard
                    let drag = ScrollDrag(
                        axis: edge.axis, container: tree.frame, window: viewport.window ?? tree.frame,
                        keyboard: viewport.keyboard, bars: viewport.bars, target: nil, direction: edge.direction,
                        reversed: edge.isBackward)
                else { return false }
                // Coasting saves drags here, and no target can be skipped.
                perform(drag, container: tree.frame, origin: tree.frame, velocity: .fast)
            }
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
        /// - Parameter app: The application showing this element, for its window, keyboard, and navigation
        ///   bars. Pass it when the app was launched by bundle identifier; `nil` uses `XCUIApplication()`.
        /// - Returns: Whether the container was visible to pull.
        @available(macOS, unavailable, message: "macOS has no pull to refresh.")
        @discardableResult
        public func pullToRefresh(in app: XCUIApplication? = nil) -> Bool {
            var viewport = ScrollViewport(of: app ?? XCUIApplication())
            viewport.refresh()
            guard let container = try? snapshot().frame,
                let drag = ScrollDrag(
                    container: container, window: viewport.window ?? container, keyboard: viewport.keyboard,
                    bars: viewport.bars, target: nil, reversed: true)
            else { return false }
            perform(
                drag, container: container, origin: container, velocity: .default,
                holdDuration: ScrollDrag.refreshHoldDuration)
            return true
        }

        /// Checks `target` against this element's frame and repeats `step`. The frame is read once,
        /// and again only while it is unusable.
        func stepUntilHittable(_ target: XCUIElement, maxAttempts: Int, step: (_ viewport: CGRect) -> Void) -> Bool {
            var viewport = CGRect.null
            return stepUntil(maxAttempts: maxAttempts) {
                if !FrameGeometry.isUsable(viewport) { viewport = (try? self.snapshot().frame) ?? .null }
                return target.isSafelyHittable(within: viewport)
            } step: {
                step(viewport)
            }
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
        ) -> (isHittable: Bool, gestures: Int) {
            var gestures = 0
            var viewport = ScrollViewport(of: app ?? XCUIApplication())
            var identifier = ""
            var progress = ScrollProgress()
            var reversed = reveal.isBackward
            for _ in 0..<max(0, maxAttempts) {
                viewport.refresh()
                // One snapshot of the receiver gives the containers, the target's frame, and whether
                // the last drag moved anything.
                guard let tree = (try? snapshot()).map(ElementNode.init) else { continue }
                var targetFrame = tree.frame(of: identifier)
                // Asking whether the target exists first avoids the seconds a failing snapshot retries.
                if targetFrame == nil, target.exists, let found = try? target.snapshot() {
                    identifier = found.identifier
                    targetFrame = found.frame
                }
                let origin = tree.frame
                let window = viewport.window ?? origin
                if isHittableElement(frame: targetFrame, within: window, isHittable: { target.isHittable }) {
                    return (true, gestures)
                }
                // At the end of the content, drag back instead.
                progress.record(tree.scrollPosition)
                if progress.hasReachedEnd() { reversed.toggle() }
                let owner = tree.owningScrollContainer(of: identifier)
                let container = owner?.container ?? origin
                guard
                    let drag = ScrollDrag(
                        axis: reveal.axis, container: container, window: window, keyboard: viewport.keyboard,
                        bars: viewport.bars, target: owner?.target, direction: reveal.direction, reversed: reversed)
                else { return (false, gestures) }
                perform(drag, container: container, origin: origin)
                gestures += 1
            }
            viewport.refresh()
            return (target.isSafelyHittable(within: viewport.window), gestures)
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

    /// Says how many of the allowed gestures a failed scroll made, and why it made fewer.
    func scrollFailureMessage(name: String, gestures: Int, maxAttempts: Int) -> String {
        let made = "\(name) was not hittable after \(gestures) scroll gestures"
        guard gestures < maxAttempts else { return made + "." }
        return made + " of \(maxAttempts) allowed: the container could not be read, or had no visible area to drag in."
    }

    /// The scroll wheel deltas that move the content most of a viewport toward `reveal`.
    func wheelDelta(revealing reveal: ScrollReveal, viewport: CGRect) -> CGVector {
        let motion = reveal.contentMotion
        return CGVector(
            dx: motion.dx * viewport.width * ScrollDrag.stepFraction,
            dy: motion.dy * viewport.height * ScrollDrag.stepFraction)
    }
#endif
