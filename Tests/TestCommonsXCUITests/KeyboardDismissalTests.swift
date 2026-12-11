#if os(macOS) || os(iOS) || os(visionOS)
    import CoreGraphics
    import Testing

    @testable import TestCommonsXCUI

    struct KeyboardDismissalTests {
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
    }
#endif
