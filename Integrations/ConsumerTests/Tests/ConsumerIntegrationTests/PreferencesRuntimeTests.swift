import Foundation
import Testing
import SwiftTestCommons
import UserDefault

private enum FixtureMode: String, Codable { case first, second }

@UserDefaultDataStore
private struct FixturePreferences {
    @UserDefaultRecord(defaultValue: 7)
    var count: Int
    var optionalName: String?
    @UserDefaultRecord(defaultValue: FixtureMode.first, coding: .plist)
    var mode: FixtureMode
}

@Test func `generated preferences persist in a temporary suite and return to defaults when removed`() throws {
    try withTemporaryUserDefaults { suite in
        var first = FixturePreferences(userDefaults: suite.defaults)
        #expect(first.count == 7)
        #expect(first.optionalName == nil)
        #expect(first.mode == .first)
        first.count = 12
        first.optionalName = "fixture"
        first.mode = .second
        let reopened = try #require(UserDefaults(suiteName: suite.suiteName))
        let second = FixturePreferences(userDefaults: reopened)
        #expect(second.count == 12)
        #expect(second.optionalName == "fixture")
        #expect(second.mode == .second)
        first.optionalName = nil
        #expect(second.optionalName == nil)
        suite.remove()
        #expect(second.count == 7)
        #expect(second.mode == .first)
    }
}

@Test func `generated stores in separate suites do not share values`() throws {
    try withTemporaryUserDefaults { first in
        try withTemporaryUserDefaults { second in
            var store = FixturePreferences(userDefaults: first.defaults)
            store.count = 99
            #expect(FixturePreferences(userDefaults: second.defaults).count == 7)
        }
    }
}

@Test func `generated stores read seeded values, which are cleared afterward`() throws {
    let values: [String: any Sendable] = ["count": 21, "optionalName": "seeded"]
    let suiteName = try withTemporaryUserDefaults(values: values) { suite in
        let store = FixturePreferences(userDefaults: suite.defaults)
        #expect(store.count == 21)
        #expect(store.optionalName == "seeded")
        #expect(store.mode == .first)
        return suite.suiteName
    }
    let cleared = try #require(UserDefaults(suiteName: suiteName))
    #expect(FixturePreferences(userDefaults: cleared).count == 7)
}
