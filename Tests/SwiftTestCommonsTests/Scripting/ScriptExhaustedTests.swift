import Testing
import SwiftTestCommons

struct ScriptExhaustedTests {
    @Test func `the description names the call index and the script length`() {
        let error = ScriptExhausted(scriptedCount: 2, callIndex: 3)
        #expect(error.description == "Call at index 3 found no scripted value; the script held 2")
        #expect(error != ScriptExhausted(scriptedCount: 2, callIndex: 2))
    }
}
