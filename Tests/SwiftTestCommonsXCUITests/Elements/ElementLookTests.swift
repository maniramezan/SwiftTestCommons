#if XCUI_AUTOMATION
    import CoreGraphics
    import Testing

    @testable import SwiftTestCommonsXCUI

    @MainActor
    struct ElementLookTests {
        @Test(arguments: [
            CGRect?.none, .zero, CGRect(x: 10, y: 10, width: 0, height: 44), .infinite, .null,
            CGRect(x: CGFloat.nan, y: 0, width: 80, height: 44),
        ])
        func `hittability is not asked without a usable frame`(frame: CGRect?) {
            var asked = false
            let hittable = isHittableElement(frame: frame) {
                asked = true
                return true
            }
            #expect(!hittable)
            #expect(!asked)
        }

        @Test(arguments: [true, false])
        func `hittability is asked for a usable frame`(hittable: Bool) {
            #expect(isHittableElement(frame: CGRect(x: 0, y: 0, width: 80, height: 44)) { hittable } == hittable)
        }

        @Test func `hittability is not asked outside the viewport`() {
            let viewport = CGRect(x: 0, y: 0, width: 400, height: 800)
            var asked = 0
            let ask = { () -> Bool in
                asked += 1
                return true
            }
            #expect(
                !isHittableElement(
                    frame: CGRect(x: 0, y: 900, width: 80, height: 44), within: viewport, isHittable: ask))
            #expect(!isHittableElement(frame: nil, within: viewport, isHittable: ask))
            #expect(
                !isHittableElement(frame: CGRect(x: 0, y: 0, width: 80, height: 44), within: .null, isHittable: ask))
            #expect(asked == 0)
            #expect(
                isHittableElement(frame: CGRect(x: 0, y: 780, width: 80, height: 44), within: viewport, isHittable: ask)
            )
            #expect(asked == 1)
        }

        @Test func `each attribute is read from the app at most once`() {
            var reads: [String] = []
            let snapshot = FakeSnapshot()
            let look = ElementLook(
                exists: {
                    reads.append("exists")
                    return true
                },
                snapshot: {
                    reads.append("snapshot")
                    return snapshot
                },
                isHittable: {
                    reads.append("hittable")
                    return true
                })
            let condition = ElementCondition.all([.exists, .exists, .enabled, .label(""), .hittable, .hittable])
            #expect(condition.holds(look))
            #expect(reads == ["exists", "snapshot", "hittable"])
        }

        @Test func `a missing element is read only once`() {
            var reads = 0
            let look = ElementLook(
                exists: { false },
                snapshot: {
                    reads += 1
                    return nil
                }, isHittable: { true })
            #expect(!ElementCondition.any([.enabled, .selected, .hittable]).holds(look))
            #expect(reads == 1)
        }
    }
#endif
