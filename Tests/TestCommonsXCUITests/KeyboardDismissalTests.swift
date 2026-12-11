#if os(macOS) || os(iOS) || os(visionOS)
    import CoreGraphics
    import Testing

    @testable import TestCommonsXCUI

    struct KeyboardDismissalTests {
        private let screen = CGRect(x: 0, y: 0, width: 440, height: 956)

        @Test
        func keyboardOverlappingTheScreenIsShown() {
            let keyboard = CGRect(x: 0, y: 620, width: 440, height: 336)
            #expect(keyboardIsOnScreen(keyboardFrames: [keyboard], screen: screen))
        }

        @Test
        func keyboardBelowTheScreenIsHidden() {
            let keyboard = CGRect(x: 0, y: 956, width: 440, height: 336)
            #expect(!keyboardIsOnScreen(keyboardFrames: [keyboard], screen: screen))
        }

        @Test
        func emptyOrNoKeyboardFramesAreHidden() {
            #expect(!keyboardIsOnScreen(keyboardFrames: [], screen: screen))
            #expect(!keyboardIsOnScreen(keyboardFrames: [.zero], screen: screen))
        }

        @Test
        func sliversUnderOnePointDoNotCount() {
            let sliver = CGRect(x: 0, y: 955.5, width: 440, height: 336)
            #expect(!keyboardIsOnScreen(keyboardFrames: [sliver], screen: screen))
        }

        @Test
        func anyOnScreenKeyboardAmongSeveralCounts() {
            let hidden = CGRect(x: 0, y: 1200, width: 440, height: 336)
            let shown = CGRect(x: 0, y: 700, width: 440, height: 256)
            #expect(keyboardIsOnScreen(keyboardFrames: [hidden, shown], screen: screen))
        }

        @Test
        func negativeSizeFramesAreStandardized() {
            let flipped = CGRect(x: 440, y: 956, width: -440, height: -300)
            #expect(keyboardIsOnScreen(keyboardFrames: [flipped], screen: screen))
        }
    }
#endif
