import Testing
import SwiftTestCommons

struct ExhaustionPolicyTests {
    @Test func `the returning and throwing shorthands answer with a success or a failure`() throws {
        var returning = ScriptedValues<Result<Int, any Error>>([], exhaustion: .returning(4))
        #expect(try returning.next().get() == 4)
        var throwing = ScriptedValues<Result<Int, any Error>>([], exhaustion: .throwing(TestError("late")))
        let outcome = try throwing.next()
        #expect(throws: TestError("late")) { try outcome.get() }
    }
}
