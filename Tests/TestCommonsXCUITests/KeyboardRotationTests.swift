#if XCUI_GESTURES
    import CoreGraphics
    import Testing

    @testable import TestCommonsXCUI

    struct KeyboardRotationTests {
        private let window = CGRect(x: 0, y: 0, width: 874, height: 402)
        private let upright = CGRect(x: 75, y: 238, width: 724, height: 162)
        /// The same keyboard in portrait screen coordinates, for each way the device can lie.
        private static let sideways = [
            CGRect(x: 2, y: 75, width: 162, height: 724), CGRect(x: 238, y: 75, width: 162, height: 724),
        ]

        @Test(arguments: sideways)
        func aSidewaysKeyboardIsTurnedToTheBottomOfTheWindow(keyboard: CGRect) {
            #expect(KeyboardRotation.upright(keyboard, in: window) == upright)
        }

        @Test func aKeyFollowsItsKeyboard() throws {
            let rotation = try #require(KeyboardRotation(of: Self.sideways[0], in: window))
            let key = CGRect(x: 10, y: 700, width: 40, height: 90)
            #expect(rotation.apply(to: key, in: window) == CGRect(x: 700, y: 352, width: 90, height: 40))
        }

        @Test func aKeyboardThatFitsIsLeftAlone() {
            #expect(KeyboardRotation.upright(upright, in: window) == upright)
            let portrait = CGRect(x: 0, y: 0, width: 402, height: 874)
            let keyboard = CGRect(x: 0, y: 583, width: 402, height: 233)
            #expect(KeyboardRotation.upright(keyboard, in: portrait) == keyboard)
            #expect(KeyboardRotation(of: .null, in: window) == nil)
            #expect(KeyboardRotation(of: .infinite, in: window) == nil)
        }

        @Test(arguments: [
            CGRect(x: -162, y: 75, width: 162, height: 724), CGRect(x: 402, y: 75, width: 162, height: 724),
        ])
        func aSidewaysHiddenKeyboardIsHidden(keyboard: CGRect) {
            #expect(keyboardVisibility(of: [keyboard], appFrame: window) == .hidden)
        }

        @Test @MainActor func aScrollKeepsItsRoomAboveASidewaysKeyboard() throws {
            var viewport = ScrollViewport(window: { window }, keyboard: { Self.sideways[0] })
            viewport.refresh()
            #expect(viewport.keyboard == upright)
            let bar = CGRect(x: 0, y: 24, width: 874, height: 54)
            let drag = try #require(
                ScrollDrag(container: window, window: window, keyboard: viewport.keyboard, bars: [bar], target: nil))
            #expect(drag.start.y < upright.minY)
            #expect(drag.end.y > bar.maxY)
        }
    }
#endif
