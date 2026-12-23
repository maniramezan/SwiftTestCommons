import Foundation
import Testing
import SwiftTestCommons

struct FixtureEnvironmentTests {
    @Test func `overrides add and remove variables without changing the base environment`() {
        let base = ["KEEP": "yes", "REMOVE": "old"]
        let result = fixtureEnvironment(base: base, overrides: ["REMOVE": nil, "ADD": "new"])
        #expect(result == ["KEEP": "yes", "ADD": "new"])
        #expect(base["REMOVE"] == "old")
    }
}
