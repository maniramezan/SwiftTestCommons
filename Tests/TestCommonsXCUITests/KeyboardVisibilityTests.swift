#if os(macOS) || os(iOS) || os(visionOS)
    import CoreGraphics
    import Testing

    @testable import TestCommonsXCUI

    struct KeyboardVisibilityTests {
        private let app = CGRect(x: 0, y: 0, width: 440, height: 956)

        @Test
        func keyboardOverlappingTheAppIsShown() {
            let keyboard = CGRect(x: 0, y: 620, width: 440, height: 336)
            #expect(keyboardVisibility(of: [keyboard], appFrame: app) == .shown)
        }

        @Test
        func keyboardBelowTheAppIsHidden() {
            let keyboard = CGRect(x: 0, y: 956, width: 440, height: 336)
            #expect(keyboardVisibility(of: [keyboard], appFrame: app) == .hidden)
        }

        @Test
        func emptyOrNoKeyboardFramesAreHidden() {
            #expect(keyboardVisibility(of: [], appFrame: app) == .hidden)
            #expect(keyboardVisibility(of: [.zero], appFrame: app) == .hidden)
        }

        @Test
        func sliversUnderOnePointDoNotCount() {
            let sliver = CGRect(x: 0, y: 955.5, width: 440, height: 336)
            #expect(keyboardVisibility(of: [sliver], appFrame: app) == .hidden)
        }

        @Test
        func anyShownKeyboardAmongSeveralCounts() {
            let hidden = CGRect(x: 0, y: 1200, width: 440, height: 336)
            let shown = CGRect(x: 0, y: 700, width: 440, height: 256)
            #expect(keyboardVisibility(of: [hidden, shown], appFrame: app) == .shown)
        }

        @Test
        func negativeSizeFramesAreStandardized() {
            let flipped = CGRect(x: 440, y: 956, width: -440, height: -300)
            #expect(keyboardVisibility(of: [flipped], appFrame: app) == .shown)
        }

        @Test(arguments: [
            CGRect.null,
            CGRect.infinite,
            CGRect(x: CGFloat.nan, y: 700, width: 440, height: 256),
            CGRect(x: 0, y: 700, width: CGFloat.infinity, height: 256),
        ])
        func framesWithoutGeometryAreUnknown(frame: CGRect) {
            #expect(keyboardVisibility(of: [frame], appFrame: app) == .unknown)
        }

        @Test
        func aShownKeyboardOutweighsAnUnreadableOne() {
            let shown = CGRect(x: 0, y: 700, width: 440, height: 256)
            #expect(keyboardVisibility(of: [.null, shown], appFrame: app) == .shown)
        }

        @Test(arguments: [CGRect.null, CGRect.zero, CGRect.infinite])
        func anUnusableAppFrameIsUnknown(appFrame: CGRect) {
            let keyboard = CGRect(x: 0, y: 620, width: 440, height: 336)
            #expect(keyboardVisibility(of: [keyboard], appFrame: appFrame) == .unknown)
        }

        @Test
        func theOneKeyCenteredInTheAppIsTappable() {
            let key = CGRect(x: 340, y: 880, width: 90, height: 44)
            let below = CGRect(x: 340, y: 1200, width: 90, height: 44)
            #expect(singleTappableFrame(among: [key, below], appFrame: app) == key)
        }

        @Test
        func aKeyWhoseCenterIsOffScreenIsNotTappable() {
            let partly = CGRect(x: 340, y: 940, width: 90, height: 44)
            #expect(singleTappableFrame(among: [partly], appFrame: app) == nil)
        }

        @Test
        func noneOrSeveralTappableKeysGiveNothing() {
            let first = CGRect(x: 10, y: 880, width: 90, height: 44)
            let second = CGRect(x: 340, y: 880, width: 90, height: 44)
            #expect(singleTappableFrame(among: [], appFrame: app) == nil)
            #expect(singleTappableFrame(among: [first, second], appFrame: app) == nil)
        }

        @Test(arguments: [
            CGRect.zero, CGRect(x: 200, y: 500, width: 0, height: 0), CGRect(x: 200, y: 500, width: 90, height: 0),
        ])
        func emptyKeyFramesAreNotTappable(frame: CGRect) {
            #expect(singleTappableFrame(among: [frame], appFrame: app) == nil)
            let key = CGRect(x: 340, y: 880, width: 90, height: 44)
            #expect(singleTappableFrame(among: [frame, key], appFrame: app) == key)
        }

        @Test
        func keysWithoutGeometryOrAnUnusableAppAreNotTappable() {
            let key = CGRect(x: 340, y: 880, width: 90, height: 44)
            #expect(singleTappableFrame(among: [.null, .infinite], appFrame: app) == nil)
            #expect(singleTappableFrame(among: [key], appFrame: .null) == nil)
        }

        @Test
        func theTapOffsetIsTheCenterFromTheAppsCorner() {
            let key = CGRect(x: 340, y: 880, width: 90, height: 44)
            #expect(tapOffset(of: key, in: app) == CGVector(dx: 385, dy: 902))
            let shifted = CGRect(x: 20, y: 40, width: 440, height: 956)
            #expect(tapOffset(of: key, in: shifted) == CGVector(dx: 365, dy: 862))
        }
    }
#endif
