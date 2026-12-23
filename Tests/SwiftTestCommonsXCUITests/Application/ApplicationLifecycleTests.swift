#if XCUI_AUTOMATION
    import Testing
    import XCTest

    @testable import SwiftTestCommonsXCUI

    struct ApplicationLifecycleTests {
        @Test func statesHaveReadableNames() {
            #expect(stateName(.unknown) == "in an unknown state")
            #expect(stateName(.notRunning) == "not running")
            #expect(stateName(.runningBackground) == "running in the background")
            #expect(stateName(.runningForeground) == "running in the foreground")
            #if !os(macOS)
                #expect(stateName(.runningBackgroundSuspended) == "suspended in the background")
            #endif
        }

        @Test func onlyAStateWithAProcessIsRunning() {
            #expect(!isRunning(.unknown))
            #expect(!isRunning(.notRunning))
            #expect(isRunning(.runningBackground))
            #expect(isRunning(.runningForeground))
        }
    }
#endif
