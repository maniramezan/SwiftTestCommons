import Testing
import SwiftTestCommons

struct ScriptedValuesTests {
    @Test func aScriptFailsAfterItsLastValueByDefault() throws {
        var script = ScriptedValues([1])
        #expect(try script.next() == 1)
        #expect(throws: ScriptExhausted(scriptedCount: 1, callIndex: 1)) { try script.next() }
        #expect(throws: ScriptExhausted(scriptedCount: 1, callIndex: 2)) { try script.next() }
    }

    @Test func repeatingKeepsTheLastValue() throws {
        var script = ScriptedValues([1, 2], exhaustion: .repeatLast)
        #expect(script.remainingCount == 2)
        #expect(try script.next() == 1)
        #expect(try script.next() == 2)
        #expect(script.remainingCount == 0)
        #expect(try script.next() == 2)
        #expect(script.remainingCount == 0)
        var empty = ScriptedValues<Int>([], exhaustion: .repeatLast)
        #expect(throws: ScriptExhausted(scriptedCount: 0, callIndex: 0)) { try empty.next() }
    }

    @Test func aFallbackAnswersEveryLaterCall() throws {
        var script = ScriptedValues<Int>([], exhaustion: .fallback(3))
        #expect(try script.next() == 3)
        #expect(try script.next() == 3)
    }

    @Test func appendedValuesExtendAnExhaustedScript() throws {
        var script = ScriptedValues<Int>([])
        #expect(throws: ScriptExhausted.self) { try script.next() }
        script.append(5)
        #expect(script.remainingCount == 1)
        #expect(try script.next() == 5)
    }
}
