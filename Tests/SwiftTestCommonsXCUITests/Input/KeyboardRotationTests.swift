#if XCUI_GESTURES
    import CoreGraphics
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct KeyboardRotationTests {
        private let window = CGRect(x: 0, y: 0, width: 874, height: 402)
        private let upright = CGRect(x: 75, y: 238, width: 724, height: 162)
        /// The same keyboard in portrait screen coordinates, for each way the device can lie.
        private static let sideways = [
            CGRect(x: 2, y: 75, width: 162, height: 724), CGRect(x: 238, y: 75, width: 162, height: 724),
        ]

        @Test(arguments: sideways)
        func `a sideways keyboard is turned to the bottom of the window`(keyboard: CGRect) {
            #expect(KeyboardRotation.upright(keyboard, in: window) == upright)
            #expect(keyboardVisibility(of: [keyboard], appFrame: window) == .shown(upright))
        }

        @Test func `keys are turned the way their keyboard is`() {
            let key = CGRect(x: 10, y: 700, width: 40, height: 90)
            let turned = CGRect(x: 700, y: 352, width: 90, height: 40)
            #expect(uprightKeyFrames([key], of: [Self.sideways[0]], appFrame: window) == [turned])
            #expect(uprightKeyFrames([key], of: [.null, Self.sideways[0]], appFrame: window) == [turned])
            #expect(uprightKeyFrames([turned], of: [upright], appFrame: window) == [turned])
            #expect(uprightKeyFrames([turned], of: [], appFrame: window) == [turned])
        }

        @Test func `a keyboard that fits its window is left alone`() {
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
        func `a sideways keyboard past the edge is hidden`(keyboard: CGRect) {
            #expect(keyboardVisibility(of: [keyboard], appFrame: window) == .hidden)
        }
    }
#endif
