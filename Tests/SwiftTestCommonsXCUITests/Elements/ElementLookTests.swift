#if XCUI_AUTOMATION
    import CoreGraphics
    import Foundation
    import Testing
    import XCTest

    @testable import SwiftTestCommonsXCUI

    @MainActor
    struct ElementLookTests {
        @Test(arguments: [
            CGRect?.none, .zero, CGRect(x: 10, y: 10, width: 0, height: 44), .infinite, .null,
            CGRect(x: CGFloat.nan, y: 0, width: 80, height: 44),
        ])
        func `hittability is not asked without a usable frame`(frame: CGRect?) {
            var asked = false
            let hittable = isHittableElement(frame: frame) {
                asked = true
                return true
            }
            #expect(!hittable)
            #expect(!asked)
        }

        @Test(arguments: [true, false])
        func `hittability is asked for a usable frame`(hittable: Bool) {
            #expect(isHittableElement(frame: CGRect(x: 0, y: 0, width: 80, height: 44)) { hittable } == hittable)
        }

        @Test func `hittability is not asked outside the viewport`() {
            let viewport = CGRect(x: 0, y: 0, width: 400, height: 800)
            var asked = 0
            let ask = { () -> Bool in
                asked += 1
                return true
            }
            #expect(
                !isHittableElement(
                    frame: CGRect(x: 0, y: 900, width: 80, height: 44), within: viewport, isHittable: ask))
            #expect(!isHittableElement(frame: nil, within: viewport, isHittable: ask))
            #expect(
                !isHittableElement(frame: CGRect(x: 0, y: 0, width: 80, height: 44), within: .null, isHittable: ask))
            #expect(asked == 0)
            #expect(
                isHittableElement(frame: CGRect(x: 0, y: 780, width: 80, height: 44), within: viewport, isHittable: ask)
            )
            #expect(asked == 1)
        }

        @Test func `each attribute is read from the app at most once`() {
            var reads: [String] = []
            let snapshot = FakeSnapshot()
            let look = ElementLook(
                exists: {
                    reads.append("exists")
                    return true
                },
                snapshot: {
                    reads.append("snapshot")
                    return snapshot
                },
                isHittable: {
                    reads.append("hittable")
                    return true
                })
            let condition = ElementCondition.all([.exists, .exists, .enabled, .label(""), .hittable, .hittable])
            #expect(condition.holds(look))
            #expect(reads == ["exists", "snapshot", "hittable"])
        }

        @Test func `a missing element is read only once`() {
            var reads = 0
            let look = ElementLook(
                exists: { false },
                snapshot: {
                    reads += 1
                    return nil
                }, isHittable: { true })
            #expect(!ElementCondition.any([.enabled, .selected, .hittable]).holds(look))
            #expect(reads == 1)
        }

        private struct ReadError: LocalizedError {
            let errorDescription: String?
        }

        /// An app of 400 by 800 points that holds `children` in one window.
        private func app(_ children: FakeSnapshot...) -> FakeSnapshot {
            let screen = CGRect(x: 0, y: 0, width: 400, height: 800)
            let window = FakeSnapshot {
                $0.elementType = .window
                $0.frame = screen
                $0.children = children
            }
            return FakeSnapshot {
                $0.elementType = .application
                $0.frame = screen
                $0.children = [window]
            }
        }

        @Test func `an element inside the app is on screen without asking for hittability`() {
            let element = FakeSnapshot { $0.identifier = "row" }
            var asked = false
            let look = ElementLook(
                exists: { true }, snapshot: { element },
                isHittable: {
                    asked = true
                    return false
                })
            #expect(look.isOnScreen { app(element) })
            #expect(look.unmetReason == nil)
            #expect(!asked)
        }

        @Test func `an element that cannot be read is off screen with the error as the reason`() {
            var readApp = false
            let look = ElementLook(
                exists: { true }, snapshot: { throw ReadError(errorDescription: "Multiple matches.") },
                isHittable: { true })
            let onScreen = look.isOnScreen {
                readApp = true
                return app()
            }
            #expect(!onScreen)
            #expect(!readApp)
            #expect(look.unmetReason == "Its snapshot could not be read: Multiple matches.")
        }

        @Test(arguments: [CGRect.zero, CGRect(x: 10, y: 10, width: 80, height: 0), .infinite])
        func `the app is not read for an element without a usable frame`(frame: CGRect) {
            var readApp = false
            let look = ElementLook(FakeSnapshot { $0.frame = frame })
            let onScreen = look.isOnScreen {
                readApp = true
                return app()
            }
            #expect(!onScreen)
            #expect(!readApp)
            #expect(look.unmetReason?.hasSuffix("has no area.") == true)
        }

        @Test func `an app that cannot be read leaves the element off screen`() {
            let look = ElementLook(FakeSnapshot())
            #expect(!look.isOnScreen { throw ReadError(errorDescription: "Not running.") })
            #expect(look.unmetReason == "The app's snapshot could not be read: Not running.")
        }

        @Test func `an element outside the app keeps the geometry's reason`() {
            let element = FakeSnapshot { $0.frame = CGRect(x: 0, y: 900, width: 80, height: 44) }
            let look = ElementLook(element)
            #expect(!look.isOnScreen { app(element) })
            #expect(look.unmetReason?.contains("lies outside the app's frame") == true)
        }

        @Test(arguments: [true, false])
        func `an element the app does not hold is on screen only when hittable`(hittable: Bool) {
            let look = ElementLook(FakeSnapshot(), isHittable: hittable)
            #expect(look.isOnScreen { app() } == hittable)
            #expect(
                look.unmetReason
                    == (hittable ? nil : "The app's snapshot does not hold it, and it is not hittable."))
        }

        @Test func `hittability is not asked of an element that left while the app was read`() {
            var isGone = false
            var asked = false
            let look = ElementLook(
                exists: { !isGone }, snapshot: { isGone ? nil : FakeSnapshot() },
                isHittable: {
                    asked = true
                    return true
                })
            let onScreen = look.isOnScreen {
                isGone = true
                return app()
            }
            #expect(!onScreen)
            #expect(!asked)
        }
    }
#endif
