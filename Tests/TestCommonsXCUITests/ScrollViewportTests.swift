#if XCUI_GESTURES
    import CoreGraphics
    import Testing

    @testable import TestCommonsXCUI

    @MainActor
    struct ScrollViewportTests {
        private let window = CGRect(x: 0, y: 0, width: 400, height: 800)

        @Test func theWindowIsReadUntilItIsUsableAndThenKept() {
            var frames: [CGRect?] = [nil, .null, window]
            var viewport = ScrollViewport(window: { frames.removeFirst() }, keyboard: { nil })
            viewport.refresh()
            #expect(viewport.window == nil)
            viewport.refresh()
            #expect(viewport.window == nil)
            viewport.refresh()
            viewport.refresh()
            #expect(viewport.window == window)
            #expect(frames.isEmpty)
        }

        @Test(arguments: [CGRect?.none, .zero, CGRect(x: 0, y: 400, width: 0, height: 0)])
        func aKeyboardHiddenTwiceInARowIsReadNoMore(keyboard: CGRect?) {
            var reads = 0
            var viewport = ScrollViewport(
                window: { window },
                keyboard: {
                    reads += 1
                    return keyboard
                })
            for _ in 0..<4 { viewport.refresh() }
            #expect(viewport.keyboard == nil)
            #expect(reads == 2)
        }

        @Test func aKeyboardStillSlidingInIsFoundByTheNextRead() {
            let shown = CGRect(x: 0, y: 500, width: 400, height: 300)
            var frames = [shown.offsetBy(dx: 0, dy: 300), shown]
            var viewport = ScrollViewport(window: { window }, keyboard: { frames.removeFirst() })
            viewport.refresh()
            #expect(viewport.keyboard == nil)
            viewport.refresh()
            #expect(viewport.keyboard == shown)
        }

        @Test func theBarsAreReadBeforeEveryGesture() {
            let expanded = CGRect(x: 0, y: 60, width: 400, height: 100)
            let collapsed = CGRect(x: 0, y: 60, width: 400, height: 50)
            var frames = [[expanded], [collapsed], []]
            var viewport = ScrollViewport(
                window: { window }, keyboard: { nil }, bars: { frames.removeFirst() })
            viewport.refresh()
            #expect(viewport.bars == [expanded])
            viewport.refresh()
            #expect(viewport.bars == [collapsed])
            viewport.refresh()
            #expect(viewport.bars.isEmpty)
        }

        @Test func aShownKeyboardIsReadAgainUntilItLeaves() {
            let shown = CGRect(x: 0, y: 500, width: 400, height: 300)
            let hidden = shown.offsetBy(dx: 0, dy: 300)
            var frames = [shown, shown, hidden, hidden]
            var viewport = ScrollViewport(window: { window }, keyboard: { frames.removeFirst() })
            viewport.refresh()
            #expect(viewport.keyboard == shown)
            viewport.refresh()
            viewport.refresh()
            viewport.refresh()
            viewport.refresh()
            #expect(viewport.keyboard == nil)
            #expect(frames.isEmpty)
        }
    }
#endif
