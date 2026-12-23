#if XCUI_GESTURES
    import CoreGraphics
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct KeyboardVisibilityTests {
        private let app = CGRect(x: 0, y: 0, width: 440, height: 956)

        @Test
        func `a keyboard overlapping the app is shown`() {
            let keyboard = CGRect(x: 0, y: 620, width: 440, height: 336)
            #expect(keyboardVisibility(of: [keyboard], appFrame: app) == .shown(keyboard))
        }

        @Test
        func `a keyboard below the app is hidden`() {
            let keyboard = CGRect(x: 0, y: 956, width: 440, height: 336)
            #expect(keyboardVisibility(of: [keyboard], appFrame: app) == .hidden)
        }

        @Test
        func `empty frames or no frames mean a hidden keyboard`() {
            #expect(keyboardVisibility(of: [], appFrame: app) == .hidden)
            #expect(keyboardVisibility(of: [.zero], appFrame: app) == .hidden)
        }

        @Test
        func `a sliver under one point does not count as shown`() {
            let sliver = CGRect(x: 0, y: 955.5, width: 440, height: 336)
            #expect(keyboardVisibility(of: [sliver], appFrame: app) == .hidden)
        }

        @Test
        func `one shown keyboard among several counts`() {
            let hidden = CGRect(x: 0, y: 1200, width: 440, height: 336)
            let shown = CGRect(x: 0, y: 700, width: 440, height: 256)
            #expect(keyboardVisibility(of: [hidden, shown], appFrame: app) == .shown(shown))
        }

        @Test
        func `frames with negative sizes are standardized`() {
            let flipped = CGRect(x: 440, y: 956, width: -440, height: -300)
            #expect(keyboardVisibility(of: [flipped], appFrame: app) == .shown(flipped.standardized))
        }

        @Test(arguments: [
            CGRect.null,
            CGRect.infinite,
            CGRect(x: CGFloat.nan, y: 700, width: 440, height: 256),
            CGRect(x: 0, y: 700, width: CGFloat.infinity, height: 256),
        ])
        func `frames without geometry are unknown`(frame: CGRect) {
            #expect(keyboardVisibility(of: [frame], appFrame: app) == .unknown)
        }

        @Test
        func `a shown keyboard outweighs an unreadable one`() {
            let shown = CGRect(x: 0, y: 700, width: 440, height: 256)
            #expect(keyboardVisibility(of: [.null, shown], appFrame: app) == .shown(shown))
        }

        @Test(arguments: [CGRect.null, CGRect.zero, CGRect.infinite])
        func `an unusable app frame is unknown`(appFrame: CGRect) {
            let keyboard = CGRect(x: 0, y: 620, width: 440, height: 336)
            #expect(keyboardVisibility(of: [keyboard], appFrame: appFrame) == .unknown)
        }

        @Test
        func `the only key centered in the app is tappable`() {
            let key = CGRect(x: 340, y: 880, width: 90, height: 44)
            let below = CGRect(x: 340, y: 1200, width: 90, height: 44)
            #expect(singleTappableFrame(among: [key, below], appFrame: app) == key)
        }

        @Test
        func `a key whose center is off screen is not tappable`() {
            let partly = CGRect(x: 340, y: 940, width: 90, height: 44)
            #expect(singleTappableFrame(among: [partly], appFrame: app) == nil)
        }

        @Test
        func `none or several tappable keys give nothing`() {
            let first = CGRect(x: 10, y: 880, width: 90, height: 44)
            let second = CGRect(x: 340, y: 880, width: 90, height: 44)
            #expect(singleTappableFrame(among: [], appFrame: app) == nil)
            #expect(singleTappableFrame(among: [first, second], appFrame: app) == nil)
        }

        @Test(arguments: [
            CGRect.zero, CGRect(x: 200, y: 500, width: 0, height: 0), CGRect(x: 200, y: 500, width: 90, height: 0),
        ])
        func `empty key frames are not tappable`(frame: CGRect) {
            #expect(singleTappableFrame(among: [frame], appFrame: app) == nil)
            let key = CGRect(x: 340, y: 880, width: 90, height: 44)
            #expect(singleTappableFrame(among: [frame, key], appFrame: app) == key)
        }

        @Test
        func `keys without geometry or an unusable app are not tappable`() {
            let key = CGRect(x: 340, y: 880, width: 90, height: 44)
            #expect(singleTappableFrame(among: [.null, .infinite], appFrame: app) == nil)
            #expect(singleTappableFrame(among: [key], appFrame: .null) == nil)
        }

        @Test
        func `the tap offset runs from the app's corner to the key's center`() {
            let key = CGRect(x: 340, y: 880, width: 90, height: 44)
            #expect(tapOffset(of: key, in: app) == CGVector(dx: 385, dy: 902))
            let shifted = CGRect(x: 20, y: 40, width: 440, height: 956)
            #expect(tapOffset(of: key, in: shifted) == CGVector(dx: 365, dy: 862))
        }
    }
#endif
