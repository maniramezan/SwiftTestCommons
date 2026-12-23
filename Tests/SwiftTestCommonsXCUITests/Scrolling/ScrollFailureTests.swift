#if XCUI_GESTURES
    import CoreGraphics
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct ScrollFailureTests {
        private let container = CGRect(x: 0, y: 0, width: 874, height: 402)

        @Test func `spent attempts are counted and the frames are listed`() {
            var failure = ScrollFailure(maxAttempts: 30)
            failure.gestures = 30
            failure.container = container
            failure.viewport = ScrollViewport(window: container)
            #expect(
                failure.message(for: "Row")
                    == "Row was not hittable after 30 of 30 allowed scroll gestures. Container (0.0, 0.0, 874.0, 402.0), window (0.0, 0.0, 874.0, 402.0), keyboard none, bars []."
            )
        }

        @Test func `a missing region is named with what covers it`() {
            var failure = ScrollFailure(maxAttempts: 30)
            failure.reason = .noVisibleRegion
            failure.container = container
            failure.viewport = ScrollViewport(
                window: container, keyboard: CGRect(x: 0, y: 90, width: 874, height: 312),
                bars: [CGRect(x: 0, y: 24, width: 874, height: 54)])
            let message = failure.message(for: "Row")
            #expect(
                message.contains("after 0 of 30 allowed scroll gestures. The scroll container has no visible region"))
            #expect(message.contains("keyboard (0.0, 90.0, 874.0, 312.0), bars [(0.0, 24.0, 874.0, 54.0)]"))
        }

        @Test func `a container that was never read reports the error and no frames`() {
            var failure = ScrollFailure(maxAttempts: 2)
            failure.snapshotError = "No matches found"
            #expect(
                failure.message(for: "Row")
                    == "Row was not hittable after 0 of 2 allowed scroll gestures. The scroll container could not be read: No matches found"
            )
        }

        @Test func `a negative limit allows no gestures`() {
            #expect(ScrollFailure(maxAttempts: -3).maxAttempts == 0)
        }
    }
#endif
