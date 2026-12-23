import SwiftTestCommons
import Testing

struct CoreConsumerTests {
    @Test func `a target that links only SwiftTestCommons can script values`() throws {
        var script = ScriptedValues([1])
        #expect(try script.next() == 1)
        #expect(throws: ScriptExhausted(scriptedCount: 1, callIndex: 1)) { try script.next() }
    }
}
