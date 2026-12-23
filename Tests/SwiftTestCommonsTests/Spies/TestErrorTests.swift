import Testing
import SwiftTestCommons

struct TestErrorTests {
    @Test func `errors are equal and hash alike only when their identifiers match`() {
        #expect(TestError() == TestError())
        #expect(TestError().id.isEmpty)
        #expect(TestError("first") == TestError("first"))
        #expect(TestError("first") != TestError("second"))
        #expect(TestError("first") != TestError())
        #expect(Set([TestError("first"), TestError("first"), TestError("second")]).count == 2)
    }

    @Test func `the description includes the identifier when there is one`() {
        #expect(TestError().description == "TestError")
        #expect(TestError("timeout").description == "TestError(timeout)")
    }

    @Test func `a thrown error can be told apart from one with another identifier`() {
        #expect(throws: TestError("second")) { throw TestError("second") }
        let thrown = #expect(throws: TestError.self) { throw TestError("first") }
        #expect(thrown != TestError("second"))
    }
}
