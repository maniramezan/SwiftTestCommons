#if XCUI_AUTOMATION
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct PromptHostTests {
        @Test func theAppIsSearchedAndTheOwnerOnlyWhileItRuns() {
            #expect(PromptHost.hosts(ownerRuns: true, onlyWhileOwnerRuns: false) == [.app, .owner])
            #expect(PromptHost.hosts(ownerRuns: false, onlyWhileOwnerRuns: false) == [.app])
        }

        @Test func aLookBeforeTheFirstWaitIsSkippedWhileTheOwnerIsNotRunning() {
            #expect(PromptHost.hosts(ownerRuns: false, onlyWhileOwnerRuns: true).isEmpty)
            #expect(PromptHost.hosts(ownerRuns: true, onlyWhileOwnerRuns: true) == [.app, .owner])
        }
    }
#endif
