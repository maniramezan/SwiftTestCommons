#if XCUI_AUTOMATION
    import CoreGraphics
    import SwiftTestCommons
    import XCTest

    /// Where an element stands in one snapshot of its app, judged by frames alone.
    enum ScreenPresence: Equatable {
        /// Part of the element lies inside the app's frame and every container that holds it.
        case onScreen
        case offScreen(OffScreenReason)
        /// No node of the app's snapshot looks like the element, so its frames cannot tell.
        case notHeld

        /// Finds `element` in `app` and measures what its containers leave of it.
        ///
        /// A node looks like the element when its type, identifier, and label are the same. The
        /// only such node is the element, even when it moved between the two snapshots. Of several,
        /// only those with the element's frame count, so another element is never taken for it.
        /// - Parameters:
        ///   - element: The element's own snapshot, with a usable frame.
        ///   - app: The snapshot of the application, which holds the element's containers.
        @MainActor
        init(of element: any XCUIElementSnapshot, in app: any XCUIElementSnapshot) {
            var candidates: [Candidate] = []
            Self.visit(app, containers: []) { node, containers in
                guard node.elementType == element.elementType, node.identifier == element.identifier,
                    node.label == element.label
                else { return }
                candidates.append(Candidate(frame: node.frame, containers: containers))
            }
            if candidates.count > 1 {
                let matches = candidates.count
                candidates.removeAll { $0.frame != element.frame }
                if candidates.isEmpty {
                    self = .offScreen(.ambiguous(matches: matches, frame: element.frame))
                    return
                }
            }
            let reasons = candidates.map { $0.offScreenReason(in: app.frame) }
            if reasons.contains(nil) {
                self = .onScreen
            } else if let reason = reasons.compactMap(\.self).first {
                self = .offScreen(reason)
            } else if FrameGeometry.overlaps(element.frame, app.frame) {
                self = .notHeld
            } else {
                self = .offScreen(.outsideApp(frame: element.frame, app: app.frame))
            }
        }

        /// Visits every node with the frames that limit it, outermost first.
        ///
        /// A window is limited by nothing above it, so the frames start over at each window.
        @MainActor
        private static func visit(
            _ node: any XCUIElementSnapshot, containers: [CGRect],
            body: (_ node: any XCUIElementSnapshot, _ containers: [CGRect]) -> Void
        ) {
            let limits = node.elementType == .window ? [] : containers
            body(node, limits)
            for child in node.children {
                visit(child, containers: limits + [node.frame], body: body)
            }
        }

        /// A node that may be the element, with the frames of the containers that hold it.
        private struct Candidate {
            let frame: CGRect
            let containers: [CGRect]

            /// Why nothing of the node shows in `app`, or nil when part of it does.
            ///
            /// Containers are applied from the nearest out, so the one named is the first that leaves
            /// nothing of the node.
            func offScreenReason(in app: CGRect) -> OffScreenReason? {
                guard FrameGeometry.isUsable(frame) else { return .noArea(frame) }
                guard FrameGeometry.overlaps(frame, app) else { return .outsideApp(frame: frame, app: app) }
                var shown = frame.intersection(app)
                for container in containers.reversed() {
                    guard FrameGeometry.overlaps(shown, container) else {
                        return .cutOff(frame: frame, container: container)
                    }
                    shown = shown.intersection(container)
                }
                return nil
            }
        }
    }
#endif
