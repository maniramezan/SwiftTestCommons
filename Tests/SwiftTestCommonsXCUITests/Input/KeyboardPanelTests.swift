#if XCUI_GESTURES
    import CoreGraphics
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct KeyboardPanelTests {
        private func element(_ identifier: String, _ frame: CGRect, _ children: [ElementNode] = []) -> ElementNode {
            ElementNode(kind: .other, identifier: identifier, frame: frame, children: children)
        }

        /// A phone in landscape with a number pad: the keys start at 231, a toolbar at 187.
        private let screen = CGRect(x: 0, y: 0, width: 874, height: 402)
        private let keyboard = CGRect(x: 75, y: 231, width: 724, height: 168)

        private func window(_ panel: ElementNode) -> ElementNode {
            element("", screen, [element("", screen, [element("", screen), panel])])
        }

        private func keys() -> ElementNode {
            ElementNode(kind: .keyboard, identifier: "", frame: keyboard, children: [])
        }

        @Test
        func `the panel of a keyboard includes an accessory beside its keys`() {
            let panel = CGRect(x: 0, y: 187, width: 874, height: 215)
            let accessory = element("", CGRect(x: 0, y: 187, width: 874, height: 44))
            #expect(
                window(element("", panel, [accessory, keys()])).keyboardPanel(around: keyboard, in: screen) == panel)
        }

        @Test
        func `an accessory is found in a window that holds only the input view`() {
            let panel = CGRect(x: 0, y: 187, width: 874, height: 215)
            let inputView = element("inputView", CGRect(x: 75, y: 231, width: 724, height: 171))
            let bar = element("Toolbar", CGRect(x: 62, y: 187, width: 750, height: 44))
            #expect(window(element("", panel, [bar, inputView])).keyboardPanel(around: keyboard, in: screen) == panel)
        }

        @Test
        func `a window without the keyboard has no panel`() {
            let sheet = CGRect(x: 0, y: 62, width: 874, height: 340)
            #expect(window(element("", sheet)).keyboardPanel(around: keyboard, in: screen) == nil)
            let ownInputView = element("inputView", CGRect(x: 0, y: 80, width: 874, height: 40))
            #expect(window(element("", sheet, [ownInputView])).keyboardPanel(around: keyboard, in: screen) == nil)
            #expect(window(keys()).keyboardPanel(around: .null, in: screen) == nil)
        }

        /// iOS 26 gives the frames in the keyboard's window as if the device were upright.
        @Test
        func `a sideways window is turned to match the screen`() {
            let side = CGRect(x: 0, y: 0, width: 402, height: 874)
            let keys = ElementNode(
                kind: .keyboard, identifier: "", frame: CGRect(x: 3, y: 75, width: 168, height: 724), children: [])
            let panel = element("", CGRect(x: 0, y: 0, width: 215, height: 874), [keys])
            let window = element("", side, [element("", side, [panel])])
            #expect(
                window.keyboardPanel(around: keyboard, in: screen) == CGRect(x: 0, y: 187, width: 874, height: 215))
        }

        /// iOS 26 gives the input view upright even while the keyboard itself lies sideways.
        @Test
        func `an upright input view is matched to a sideways keyboard`() {
            let turned = KeyboardRotation.upright(CGRect(x: 2, y: 75, width: 162, height: 724), in: screen)
            let inputView = element("inputView", CGRect(x: 75, y: 238, width: 724, height: 164))
            let panel = CGRect(x: 0, y: 194, width: 874, height: 208)
            #expect(window(element("", panel, [inputView])).keyboardPanel(around: turned, in: screen) == panel)
        }
    }
#endif
