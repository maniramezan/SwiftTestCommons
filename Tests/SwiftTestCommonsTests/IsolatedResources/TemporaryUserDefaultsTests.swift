import Foundation
import Testing
import SwiftTestCommons

struct TemporaryUserDefaultsTests {
    @Test func `suites are independent, and removing one clears it for every instance`() throws {
        try withTemporaryUserDefaults { first in
            try withTemporaryUserDefaults { second in
                #expect(first.suiteName != second.suiteName)
                #expect(first.defaults.object(forKey: "setting") == nil)
                first.defaults.set("value", forKey: "setting")
                let reopened = try #require(UserDefaults(suiteName: first.suiteName))
                #expect(reopened.string(forKey: "setting") == "value")
                #expect(second.defaults.object(forKey: "setting") == nil)
                second.defaults.set("other", forKey: "setting")
                first.remove()
                first.remove()
                #expect(reopened.object(forKey: "setting") == nil)
                #expect(second.defaults.string(forKey: "setting") == "other")
            }
        }
    }

    @Test func `a fixed suite name erases earlier values and seeds the new ones`() throws {
        let name = "SwiftTestCommonsTests.\(UUID().uuidString)"
        let first = try TemporaryUserDefaults(suiteName: name, values: ["old": true])
        #expect(first.suiteName == name)
        #expect(first.defaults.bool(forKey: "old"))
        let second = try TemporaryUserDefaults(suiteName: name, values: ["count": 3, "tags": ["a", "b"]])
        defer { second.remove() }
        #expect(second.defaults.object(forKey: "old") == nil)
        #expect(second.defaults.integer(forKey: "count") == 3)
        #expect(second.defaults.stringArray(forKey: "tags") == ["a", "b"])
    }

    @Test func `a value that property lists cannot store is rejected with its key`() {
        struct Custom: Sendable {}
        #expect(throws: TemporaryUserDefaults.CreationError.unsupportedValue(key: "custom")) {
            try TemporaryUserDefaults(values: ["custom": Custom(), "valid": 1])
        }
    }

    #if !canImport(FoundationNetworking)
        // Only Apple's Foundation refuses the global domain as a suite.
        @Test func `a suite name that cannot be opened throws an error naming it`() {
            let name = UserDefaults.globalDomain
            #expect(throws: TemporaryUserDefaults.CreationError.unavailableSuite(name)) {
                try TemporaryUserDefaults(suiteName: name)
            }
        }
    #endif
}
