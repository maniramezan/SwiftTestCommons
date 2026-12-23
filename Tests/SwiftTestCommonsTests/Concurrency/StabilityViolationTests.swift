import Testing
import SwiftTestCommons

struct StabilityViolationTests {
    @Test func `the description includes the observation and the elapsed time`() {
        let violation = StabilityViolation(observation: ["saved"], elapsed: .seconds(2))
        #expect(violation.observation == ["saved"])
        #expect(violation.elapsed == .seconds(2))
        #expect(violation.description == #"Condition stopped matching after 2.0 seconds; observation: ["saved"]"#)
        #expect(violation != StabilityViolation(observation: ["saved"], elapsed: .seconds(3)))
    }
}
