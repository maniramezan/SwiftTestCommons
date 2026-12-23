import Foundation
import Testing
import SwiftTestCommons

@MainActor
struct WithTemporaryUserDefaultsTests {
    private func storedValue(in suiteName: String) -> Any? {
        UserDefaults(suiteName: suiteName)?.object(forKey: "setting")
    }

    @Test func `a synchronous body gets seeded preferences that are cleared afterward`() throws {
        let name = try withTemporaryUserDefaults(values: ["setting": "seed"]) { preferences in
            #expect(preferences.defaults.string(forKey: "setting") == "seed")
            return preferences.suiteName
        }
        #expect(storedValue(in: name) == nil)
    }

    @Test func `an asynchronous body keeps its isolation, and its preferences are cleared when it throws`() async {
        var name = ""
        await #expect(throws: TestError("body")) {
            try await withTemporaryUserDefaults(values: ["setting": 1]) { preferences in
                await Task.yield()
                name = preferences.suiteName
                #expect(preferences.defaults.integer(forKey: "setting") == 1)
                throw TestError("body")
            }
        }
        #expect(!name.isEmpty)
        #expect(storedValue(in: name) == nil)
    }
}
