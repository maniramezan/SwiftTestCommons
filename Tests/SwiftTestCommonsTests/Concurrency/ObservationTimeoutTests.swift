import Testing
import SwiftTestCommons

struct ObservationTimeoutTests {
    @Test func `the description includes the last observation`() async {
        let timeout = await #expect(throws: ObservationTimeout<[String]>.self) {
            try await waitUntil(timeout: .zero, operation: { ["pending"] }, matching: { $0.isEmpty })
        }
        #expect(timeout?.description == #"Condition did not match before the deadline; last observation: ["pending"]"#)
    }

    @Test func `timeouts are equal when their last observations are equal`() {
        let timeout = ObservationTimeout(lastObservation: 3)
        #expect(timeout.lastObservation == 3)
        #expect(timeout == ObservationTimeout(lastObservation: 3))
        #expect(timeout != ObservationTimeout(lastObservation: 4))
    }
}
