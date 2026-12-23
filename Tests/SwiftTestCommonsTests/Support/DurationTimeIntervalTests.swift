import Testing

@testable import SwiftTestCommons

struct DurationTimeIntervalTests {
    @Test func `durations convert to fractional and negative seconds`() {
        #expect(Duration.zero.timeInterval == 0)
        #expect(Duration.seconds(90).timeInterval == 90)
        #expect(Duration.milliseconds(1500).timeInterval == 1.5)
        #expect(Duration.milliseconds(-250).timeInterval == -0.25)
        #expect(abs(Duration.nanoseconds(1).timeInterval - 1e-9) < 1e-18)
    }
}
