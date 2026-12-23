#if XCUI_GESTURES
    import CoreGraphics
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct ScrollViewportTests {
        private let window = CGRect(x: 0, y: 0, width: 956, height: 440)
        /// The right pane of a split layout.
        private let detail = CGRect(x: 462, y: 0, width: 494, height: 440)

        private func region(
            of container: CGRect, keyboard: CGRect? = nil, bars: [CGRect] = [], along axis: ScrollDrag.Axis = .vertical
        ) -> CGRect? {
            ScrollViewport(window: window, keyboard: keyboard, bars: bars).visibleRegion(of: container, along: axis)
        }

        @Test func `a container is clipped to its window`() {
            #expect(region(of: detail.insetBy(dx: 0, dy: -300)) == detail)
            #expect(region(of: CGRect(x: 1000, y: 0, width: 100, height: 100)) == nil)
            #expect(region(of: .zero) == nil)
            #expect(ScrollViewport().visibleRegion(of: detail, along: .vertical) == detail)
        }

        @Test func `the region lies between the top bar and the keyboard`() {
            let bar = CGRect(x: 462, y: 20, width: 494, height: 60)
            let keyboard = CGRect(x: 0, y: 250, width: 956, height: 190)
            #expect(
                region(of: detail, keyboard: keyboard, bars: [bar])
                    == CGRect(x: 462, y: 80, width: 494, height: 170))
        }

        @Test func `a toolbar above a tab bar ends the region`() {
            let toolbar = CGRect(x: 0, y: 320, width: 956, height: 50)
            let tabBar = CGRect(x: 0, y: 370, width: 956, height: 70)
            #expect(region(of: window, bars: [tabBar, toolbar]) == CGRect(x: 0, y: 0, width: 956, height: 320))
        }

        @Test func `a tab bar at the top starts the region`() {
            let tabBar = CGRect(x: 200, y: 24, width: 556, height: 50)
            #expect(region(of: window, bars: [tabBar]) == CGRect(x: 0, y: 74, width: 956, height: 366))
        }

        @Test(arguments: [
            CGRect(x: 0, y: 20, width: 400, height: 60), CGRect(x: 0, y: 380, width: 470, height: 60),
            CGRect(x: 462, y: -80, width: 494, height: 60), CGRect(x: 462, y: 440, width: 494, height: 60), .zero,
            .null,
        ])
        func `a bar in another pane or off screen takes nothing from the region`(bar: CGRect) {
            #expect(region(of: detail, bars: [bar]) == detail)
            #expect(region(of: detail, bars: [bar], along: .horizontal) == detail)
        }

        @Test func `a bar that holds the container takes nothing from the region`() {
            let filters = CGRect(x: 0, y: 60, width: 956, height: 40)
            let bar = CGRect(x: 0, y: 20, width: 956, height: 90)
            #expect(region(of: filters, bars: [bar], along: .horizontal) == filters)
        }

        @Test(arguments: [
            CGRect(x: 0, y: 440, width: 956, height: 190), CGRect(x: 0, y: 439.5, width: 956, height: 190),
            CGRect(x: 0, y: 100, width: 400, height: 340), .zero, .null,
        ])
        func `a keyboard outside the container takes nothing from the region`(keyboard: CGRect) {
            #expect(region(of: detail, keyboard: keyboard) == detail)
        }

        @Test func `a keyboard over the whole container leaves no region`() {
            #expect(region(of: detail, keyboard: window) == nil)
        }

        @Test func `the strip under a docked keyboard is never used`() {
            let phone = CGRect(x: 0, y: 0, width: 402, height: 874)
            let keyboard = CGRect(x: 0, y: 583, width: 402, height: 233)
            let sheetBar = CGRect(x: 0, y: 500, width: 402, height: 33)
            let list = CGRect(x: 0, y: 500, width: 402, height: 374)
            let viewport = ScrollViewport(window: phone, keyboard: keyboard, bars: [sheetBar])
            #expect(
                viewport.visibleRegion(of: list, along: .vertical) == CGRect(x: 0, y: 533, width: 402, height: 50))
        }

        @Test(arguments: [
            (keyboardTop: CGFloat(150), top: CGFloat(410), height: CGFloat(770)), (700, 0, 700),
        ])
        func `a floating keyboard leaves the taller band above or below it`(
            keyboardTop: CGFloat, top: CGFloat, height: CGFloat
        ) {
            let tablet = CGRect(x: 0, y: 0, width: 820, height: 1180)
            let keyboard = CGRect(x: 250, y: keyboardTop, width: 320, height: 260)
            let viewport = ScrollViewport(window: tablet, keyboard: keyboard)
            #expect(
                viewport.visibleRegion(of: tablet, along: .vertical)
                    == CGRect(x: 0, y: top, width: 820, height: height))
        }

        @Test func `only what a drag would cross counts`() {
            let bar = CGRect(x: 0, y: 0, width: 200, height: 60)
            let keyboard = CGRect(x: 640, y: 290, width: 316, height: 150)
            let corner = CGRect(x: 0, y: 60, width: 100, height: 40)
            #expect(region(of: window, keyboard: keyboard, bars: [bar, corner]) == window)
            #expect(
                region(of: window, keyboard: keyboard, bars: [bar, corner], along: .horizontal)
                    == CGRect(x: 0, y: 60, width: 956, height: 230))
        }

        @Test func `a region too short for a drag to move the content is refused`() {
            let bar = CGRect(x: 462, y: 0, width: 494, height: 100)
            let shortest = ScrollViewport.minRegionLength
            func keyboard(leaving height: CGFloat) -> CGRect {
                CGRect(x: 0, y: 100 + height, width: 956, height: 340 - height)
            }
            #expect(region(of: detail, keyboard: keyboard(leaving: shortest), bars: [bar])?.height == shortest)
            #expect(region(of: detail, keyboard: keyboard(leaving: shortest - 1), bars: [bar]) == nil)
            #expect(region(of: detail, keyboard: keyboard(leaving: -10), bars: [bar]) == nil)
            // A horizontal drag needs room along its own axis only.
            let chips = CGRect(x: 0, y: 100, width: 956, height: 30)
            #expect(region(of: chips, along: .horizontal) == chips)
            #expect(region(of: CGRect(x: 0, y: 100, width: 30, height: 200), along: .horizontal) == nil)
        }

        @Test func `the window showing most of the container is chosen, and the first of equals`() {
            let left = CGRect(x: 0, y: 0, width: 400, height: 800)
            let right = CGRect(x: 380, y: 0, width: 420, height: 800)
            let container = CGRect(x: 390, y: 100, width: 300, height: 500)
            #expect(ScrollViewport.window(showing: container, among: [left, right]) == right)
            let taller = CGRect(x: 0, y: 0, width: 900, height: 900)
            #expect(ScrollViewport.window(showing: container, among: [right, taller]) == right)
            #expect(ScrollViewport.window(showing: .null, among: [left, right]) == left)
            #expect(ScrollViewport.window(showing: container, among: []) == nil)
        }
    }
#endif
