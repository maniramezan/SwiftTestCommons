#if XCUI_AUTOMATION
    import CoreGraphics
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct ElementNodeTests {
        private func scroll(_ frame: CGRect, _ children: [ElementNode] = []) -> ElementNode {
            ElementNode(kind: .scrollContainer, identifier: "", frame: frame, children: children)
        }

        private func element(_ identifier: String, _ frame: CGRect, _ children: [ElementNode] = []) -> ElementNode {
            ElementNode(kind: .other, identifier: identifier, frame: frame, children: children)
        }

        @Test
        func `the smallest enclosing container owns the target`() throws {
            let target = CGRect(x: 500, y: 600, width: 100, height: 40)
            let detail = CGRect(x: 462, y: 0, width: 494, height: 440)
            let tree = element(
                "", CGRect(x: 0, y: 0, width: 956, height: 440),
                [
                    scroll(
                        CGRect(x: 0, y: 0, width: 956, height: 440),
                        [
                            scroll(CGRect(x: 0, y: 0, width: 300, height: 440)),
                            scroll(detail, [element("row-9", target)]),
                        ])
                ])
            let owner = try #require(tree.owningScrollContainer(of: "row-9"))
            #expect(owner.container == detail)
            #expect(owner.target == target)
        }

        @Test
        func `empty containers and unknown identifiers are ignored`() {
            let tree = scroll(.zero, [element("row", CGRect(x: 0, y: 0, width: 10, height: 10))])
            #expect(tree.owningScrollContainer(of: "row") == nil)
            #expect(tree.owningScrollContainer(of: "missing") == nil)
            #expect(tree.owningScrollContainer(of: "") == nil)
        }

        @Test
        func `a frame is found by identifier`() {
            let row = CGRect(x: 0, y: 100, width: 10, height: 10)
            let tree = scroll(CGRect(x: 0, y: 0, width: 100, height: 100), [element("a", .zero, [element("b", row)])])
            #expect(tree.frame(of: "b") == row)
            #expect(tree.frame(of: "missing") == nil)
            #expect(tree.frame(of: "") == nil)
        }

        @Test
        @MainActor
        func `a snapshot is copied with its children`() {
            let child = FakeSnapshot { $0.identifier = "row" }
            let node = ElementNode(
                FakeSnapshot {
                    $0.elementType = .scrollView
                    $0.label = "Rows"
                    $0.children = [child]
                })
            #expect(node.kind == .scrollContainer)
            #expect(node.label == "Rows")
            #expect(ElementNode(FakeSnapshot { $0.elementType = .keyboard }).kind == .keyboard)
            #expect(node.children.map(\.identifier) == ["row"])
            #expect(node.children.map(\.kind) == [.other])
        }

        @Test
        func `the frame signature changes when any frame moves`() {
            let row = CGRect(x: 0, y: 100, width: 10, height: 10)
            let before = scroll(CGRect(x: 0, y: 0, width: 100, height: 100), [element("row", row)])
            let after = scroll(
                CGRect(x: 0, y: 0, width: 100, height: 100), [element("row", row.offsetBy(dx: 0, dy: -50))])
            #expect(before.frameSignature == [CGRect(x: 0, y: 0, width: 100, height: 100), row])
            #expect(before.frameSignature != after.frameSignature)
        }
    }
#endif
