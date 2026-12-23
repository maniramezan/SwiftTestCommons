import Testing
import SwiftTestCommons

struct ScriptedValuesTests {
    @Test func `by default every call after the last value throws with its call index`() throws {
        var script = ScriptedValues([1])
        #expect(try script.next() == 1)
        #expect(throws: ScriptExhausted(scriptedCount: 1, callIndex: 1)) { try script.next() }
        #expect(throws: ScriptExhausted(scriptedCount: 1, callIndex: 2)) { try script.next() }
    }

    @Test func `the repeating policy returns the last value again and throws for an empty script`() throws {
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

    @Test func `a fallback answers every call after the script ends`() throws {
        var script = ScriptedValues<Int>([], exhaustion: .fallback(3))
        #expect(try script.next() == 3)
        #expect(try script.next() == 3)
    }

    @Test func `a value appended to an exhausted script answers the next call`() throws {
        var script = ScriptedValues<Int>([])
        #expect(throws: ScriptExhausted.self) { try script.next() }
        script.append(5)
        #expect(script.remainingCount == 1)
        #expect(try script.next() == 5)
    }
}
