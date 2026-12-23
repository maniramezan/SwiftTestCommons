#if XCUI_AUTOMATION
    import Testing

    @testable import SwiftTestCommonsXCUI

    struct PromptHostTests {
        @Test func `the app is always searched, and the prompt's owner only while it runs`() {
            #expect(PromptHost.hosts(ownerRuns: true, onlyWhileOwnerRuns: false) == [.app, .owner])
            #expect(PromptHost.hosts(ownerRuns: false, onlyWhileOwnerRuns: false) == [.app])
        }

        @Test func `a look before the first wait is skipped while the owner is not running`() {
            #expect(PromptHost.hosts(ownerRuns: false, onlyWhileOwnerRuns: true).isEmpty)
            #expect(PromptHost.hosts(ownerRuns: true, onlyWhileOwnerRuns: true) == [.app, .owner])
        }
    }
#endif
