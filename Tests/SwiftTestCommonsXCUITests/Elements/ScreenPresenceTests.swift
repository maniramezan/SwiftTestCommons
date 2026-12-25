#if XCUI_AUTOMATION
    import CoreGraphics
    import Testing
    import XCTest

    @testable import SwiftTestCommonsXCUI

    @MainActor
    struct ScreenPresenceTests {
        private let screen = CGRect(x: 0, y: 0, width: 400, height: 800)
        private let list = CGRect(x: 0, y: 100, width: 400, height: 200)

        private func node(
            _ identifier: String = "", _ frame: CGRect, type: XCUIElement.ElementType = .other,
            _ children: [FakeSnapshot] = []
        ) -> FakeSnapshot {
            FakeSnapshot {
                $0.identifier = identifier
                $0.frame = frame
                $0.elementType = type
                $0.children = children
            }
        }

        private func app(windows: [FakeSnapshot]) -> FakeSnapshot {
            node("app", screen, type: .application, windows)
        }

        /// An app with one window that fills the screen.
        private func app(_ children: FakeSnapshot...) -> FakeSnapshot {
            app(windows: [node("", screen, type: .window, children)])
        }

        private func row(y: CGFloat, _ identifier: String = "row") -> FakeSnapshot {
            node(identifier, CGRect(x: 0, y: y, width: 400, height: 40))
        }

        @Test func `a plain container inside its window is on screen`() {
            let panel = node("panel", list, [row(y: 100)])
            #expect(ScreenPresence(of: panel, in: app(panel)) == .onScreen)
        }

        @Test func `a covered element is on screen`() {
            let covered = row(y: 100)
            #expect(ScreenPresence(of: covered, in: app(covered, node("cover", screen))) == .onScreen)
        }

        @Test func `the app and its window are on screen`() {
            let app = app(row(y: 100))
            #expect(ScreenPresence(of: app, in: app) == .onScreen)
            #expect(ScreenPresence(of: app.children[0], in: app) == .onScreen)
        }

        @Test func `a partly scrolled element is on screen`() {
            let partial = row(y: 299)
            #expect(ScreenPresence(of: partial, in: app(node("list", list, [partial]))) == .onScreen)
        }

        @Test(arguments: [60, 300, 500] as [CGFloat])
        func `an element scrolled out inside the screen is cut off by its container`(y: CGFloat) {
            let row = row(y: y)
            let content = node("content", CGRect(x: 0, y: 0, width: 400, height: 2000), [row])
            #expect(
                ScreenPresence(of: row, in: app(node("list", list, [content])))
                    == .offScreen(.cutOff(frame: row.frame, container: list)))
        }

        @Test func `the nearest container that leaves nothing is named`() {
            let card = CGRect(x: 0, y: 260, width: 400, height: 100)
            let row = row(y: 310)
            let tree = app(node("list", list, [node("card", card, [row])]))
            #expect(ScreenPresence(of: row, in: tree) == .offScreen(.cutOff(frame: row.frame, container: list)))
        }

        @Test func `containers that each show another part leave nothing`() {
            let wide = node("wide", CGRect(x: 0, y: 100, width: 400, height: 40))
            let right = CGRect(x: 200, y: 0, width: 200, height: 800)
            let left = CGRect(x: 0, y: 0, width: 200, height: 800)
            let tree = app(node("left", left, [node("right", right, [wide])]))
            #expect(ScreenPresence(of: wide, in: tree) == .offScreen(.cutOff(frame: wide.frame, container: left)))
        }

        @Test func `an element shown only beyond the edge of the screen is cut off`() {
            let wide = node("wide", CGRect(x: 300, y: 100, width: 300, height: 40))
            let beyond = CGRect(x: 400, y: 0, width: 200, height: 800)
            #expect(
                ScreenPresence(of: wide, in: app(node("page", beyond, [wide])))
                    == .offScreen(.cutOff(frame: wide.frame, container: beyond)))
        }

        @Test(arguments: [-40, 800, 900] as [CGFloat])
        func `an element beyond or touching the edge of the screen is outside the app`(y: CGFloat) {
            let row = row(y: y)
            #expect(
                ScreenPresence(of: row, in: app(row)) == .offScreen(.outsideApp(frame: row.frame, app: screen)))
        }

        @Test func `a container without a size cuts off its content`() {
            let row = row(y: 100)
            #expect(
                ScreenPresence(of: row, in: app(node("empty", .zero, [row])))
                    == .offScreen(.cutOff(frame: row.frame, container: .zero)))
        }

        @Test func `a window is limited by nothing above it`() {
            let key = node("key", CGRect(x: 0, y: 700, width: 40, height: 40))
            let keyboard = node("", CGRect(x: 0, y: 600, width: 400, height: 200), type: .window, [key])
            let main = node("", screen, type: .window, [row(y: 100)])
            #expect(ScreenPresence(of: key, in: app(windows: [main, keyboard])) == .onScreen)
            let nested = node("", CGRect(x: 0, y: 0, width: 400, height: 100), type: .window, [keyboard])
            #expect(ScreenPresence(of: key, in: app(windows: [nested])) == .onScreen)
        }

        @Test func `a window cuts off what lies outside it`() {
            let row = row(y: 100)
            let window = CGRect(x: 0, y: 600, width: 400, height: 200)
            #expect(
                ScreenPresence(of: row, in: app(windows: [node("", window, type: .window, [row])]))
                    == .offScreen(.cutOff(frame: row.frame, container: window)))
        }

        @Test func `the only match is the element even after it moved`() {
            let moved = row(y: 500)
            #expect(ScreenPresence(of: row(y: 900), in: app(moved)) == .onScreen)
            #expect(
                ScreenPresence(of: moved, in: app(row(y: 900)))
                    == .offScreen(.outsideApp(frame: row(y: 900).frame, app: screen)))
            let collapsed = node("row", CGRect(x: 0, y: 500, width: 400, height: 0))
            #expect(ScreenPresence(of: moved, in: app(collapsed)) == .offScreen(.noArea(collapsed.frame)))
        }

        @Test func `an element the app does not hold is left to hittability inside the screen only`() {
            #expect(ScreenPresence(of: row(y: 100), in: app(row(y: 100, "other"))) == .notHeld)
            let outside = row(y: 900)
            #expect(
                ScreenPresence(of: outside, in: app()) == .offScreen(.outsideApp(frame: outside.frame, app: screen)))
        }

        @Test func `a match needs the same type identifier and label`() {
            let element = row(y: 100)
            let button = node("row", element.frame, type: .button)
            let labeled = row(y: 100)
            labeled.label = "Row"
            #expect(ScreenPresence(of: element, in: app(button, labeled, row(y: 100, "other"))) == .notHeld)
        }

        @Test func `of several matches only the one with the frame counts`() {
            let shown = row(y: 100)
            let scrolledOut = row(y: 400)
            let tree = app(node("list", list, [shown, scrolledOut]))
            #expect(ScreenPresence(of: shown, in: tree) == .onScreen)
            #expect(
                ScreenPresence(of: scrolledOut, in: tree)
                    == .offScreen(.cutOff(frame: scrolledOut.frame, container: list)))
        }

        @Test func `of several matches with the frame one on screen is enough`() {
            let tree = app(node("list", list, [row(y: 400)]), row(y: 400))
            #expect(ScreenPresence(of: row(y: 400), in: tree) == .onScreen)
        }

        @Test func `several matches without the frame are never chosen from`() {
            let element = row(y: 200)
            #expect(
                ScreenPresence(of: element, in: app(row(y: 100), row(y: 150)))
                    == .offScreen(.ambiguous(matches: 2, frame: element.frame)))
        }
    }
#endif
