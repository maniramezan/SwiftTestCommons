#if XCUI_GESTURES
    import Foundation
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct ScrollRegionTests {
        @Test func partialObstructionsOnlyClipGesturesThatCrossThem() {
            let window = CGRect(x: 0, y: 0, width: 800, height: 600)
            let bar = CGRect(x: 0, y: 0, width: 200, height: 60)
            let keyboard = CGRect(x: 540, y: 400, width: 260, height: 200)
            let vertical = ScrollRegion.visible(
                container: window, window: window, keyboard: keyboard, bars: [bar], axis: .vertical)
            #expect(vertical == window)
            let horizontal = ScrollRegion.visible(
                container: window, window: window, keyboard: keyboard, bars: [bar], axis: .horizontal)
            #expect(horizontal == CGRect(x: 0, y: 60, width: 800, height: 340))
        }
    }
#endif
