#if XCUI_GESTURES
    import CoreGraphics
    import Testing

    @testable import SwiftTestCommonsXCUI

    @MainActor
    struct ScrollViewportReaderTests {
        private let window = CGRect(x: 0, y: 0, width: 400, height: 800)

        @Test func `the windows are read until one is usable and then kept`() {
            var reads: [[CGRect]] = [[], [.null], [.zero, window]]
            var reader = ScrollViewportReader(
                windows: { reads.removeFirst() }, keyboard: { _ in .hidden }, bars: { [] })
            #expect(reader.viewport(around: window).window == nil)
            #expect(reader.viewport(around: window).window == nil)
            #expect(reader.viewport(around: window).window == window)
            #expect(reader.window(showing: window) == window)
            #expect(reads.isEmpty)
        }

        @Test func `each container gets the window that shows it`() {
            let other = window.offsetBy(dx: 400, dy: 0)
            var reader = ScrollViewportReader(
                windows: { [window, other] }, keyboard: { _ in .hidden }, bars: { [] })
            #expect(reader.viewport(around: other.insetBy(dx: 20, dy: 20)).window == other)
            #expect(reader.viewport(around: window.insetBy(dx: 20, dy: 20)).window == window)
        }

        @Test func `a keyboard hidden twice in a row is read no more`() {
            var reads = 0
            var reader = ScrollViewportReader(
                windows: { [window] },
                keyboard: { _ in
                    reads += 1
                    return .hidden
                }, bars: { [] })
            for _ in 0..<4 { #expect(reader.viewport(around: window).keyboard == nil) }
            #expect(reads == 2)
        }

        @Test func `a keyboard is read again until it leaves`() {
            let shown = CGRect(x: 0, y: 500, width: 400, height: 300)
            var looks: [KeyboardVisibility] = [.unknown, .shown(shown), .hidden, .hidden]
            var reader = ScrollViewportReader(
                windows: { [window] }, keyboard: { _ in looks.removeFirst() }, bars: { [] })
            let keyboards = (0..<5).map { _ in reader.viewport(around: window).keyboard }
            #expect(keyboards == [nil, shown, nil, nil, nil])
            #expect(looks.isEmpty)
        }

        @Test func `a keyboard still sliding in is found by the next read`() {
            let shown = CGRect(x: 0, y: 500, width: 400, height: 300)
            var looks: [KeyboardVisibility] = [.hidden, .shown(shown)]
            var reader = ScrollViewportReader(
                windows: { [window] }, keyboard: { _ in looks.removeFirst() }, bars: { [] })
            #expect(reader.viewport(around: window).keyboard == nil)
            #expect(reader.viewport(around: window).keyboard == shown)
        }

        @Test func `a shown keyboard takes the height of the panel around it`() {
            let shown = CGRect(x: 0, y: 500, width: 400, height: 300)
            let panel = CGRect(x: 0, y: 450, width: 400, height: 350)
            var reader = ScrollViewportReader(
                windows: { [window] }, keyboard: { _ in .shown(shown) }, panel: { _, _ in panel }, bars: { [] })
            #expect(reader.viewport(around: window).keyboard == panel)
        }

        @Test func `the bars are read before every gesture`() {
            let expanded = CGRect(x: 0, y: 60, width: 400, height: 100)
            let collapsed = CGRect(x: 0, y: 60, width: 400, height: 50)
            var reads = [[expanded], [collapsed], []]
            var reader = ScrollViewportReader(
                windows: { [window] }, keyboard: { _ in .hidden }, bars: { reads.removeFirst() })
            let bars = (0..<3).map { _ in reader.viewport(around: window).bars }
            #expect(bars == [[expanded], [collapsed], []])
        }

        @Test func `a sideways landscape keyboard and its toolbar leave room for a drag above them`() throws {
            let landscape = CGRect(x: 0, y: 0, width: 874, height: 402)
            let bar = CGRect(x: 0, y: 24, width: 874, height: 54)
            var bars = [bar]
            var reader = ScrollViewportReader(
                windows: { [landscape] },
                keyboard: {
                    keyboardVisibility(of: [CGRect(x: 2, y: 75, width: 162, height: 724)], appFrame: $0)
                },
                bars: { bars })
            let viewport = reader.viewport(around: landscape)
            #expect(viewport.keyboard == CGRect(x: 75, y: 238, width: 724, height: 162))
            #expect(
                viewport.visibleRegion(of: landscape, along: .vertical)
                    == CGRect(x: 0, y: 78, width: 874, height: 160))

            bars.append(CGRect(x: 164, y: 75, width: 44, height: 724))
            #expect(
                reader.viewport(around: landscape).visibleRegion(of: landscape, along: .vertical)
                    == CGRect(x: 0, y: 78, width: 874, height: 116))
        }
    }
#endif
