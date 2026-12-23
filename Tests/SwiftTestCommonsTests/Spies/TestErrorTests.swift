import Testing
import SwiftTestCommons

struct TestErrorTests {
    @Test func errorsCompareByIdentifier() {
        #expect(TestError() == TestError())
        #expect(TestError().id.isEmpty)
        #expect(TestError("first") == TestError("first"))
        #expect(TestError("first") != TestError("second"))
        #expect(TestError("first") != TestError())
        #expect(Set([TestError("first"), TestError("first"), TestError("second")]).count == 2)
    }

    @Test func descriptionsNameTheIdentifier() {
        #expect(TestError().description == "TestError")
        #expect(TestError("timeout").description == "TestError(timeout)")
    }

    @Test func aScriptedFailureIsToldApartFromAnother() {
        #expect(throws: TestError("second")) { throw TestError("second") }
        let thrown = #expect(throws: TestError.self) { throw TestError("first") }
        #expect(thrown != TestError("second"))
    }
}
