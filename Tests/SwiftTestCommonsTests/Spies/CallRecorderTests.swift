import Testing
import SwiftTestCommons

struct CallRecorderTests {
    @Test func recorderPreservesOrderAndSnapshots() {
        let recorder = CallRecorder<String>()
        #expect(recorder.calls.isEmpty)
        #expect(recorder.lastCall == nil)
        recorder.record("first")
        let snapshot = recorder.calls
        recorder.record("second")
        #expect(snapshot == ["first"])
        #expect(recorder.calls == ["first", "second"])
        #expect(recorder.callCount == 2)
        #expect(recorder.lastCall == "second")
    }

    @Test func synchronousCallbacksRecordInCallOrder() {
        let recorder = CallRecorder<Int>()
        let callback: @Sendable (Int) -> Void = { recorder.record($0) }
        for value in 0..<100 { callback(value) }
        #expect(recorder.calls == Array(0..<100))
    }

    @Test func recorderRetainsEveryConcurrentCall() async {
        let recorder = CallRecorder<Int>()
        await withTaskGroup(of: Void.self) { group in
            for value in 0..<100 {
                group.addTask { recorder.record(value) }
            }
        }
        #expect(recorder.calls.sorted() == Array(0..<100))
    }

    @Test func waitsReturnOnceEnoughCallsArrive() async throws {
        let recorder = CallRecorder<Int>()
        let waiting = Task { try await recorder.waitForCalls(2, timeout: .seconds(30)) }
        recorder.record(1)
        recorder.record(2)
        #expect(try await waiting.value == [1, 2])
        await #expect(throws: ObservationTimeout(lastObservation: [1, 2])) {
            try await recorder.waitForCalls(3, timeout: .milliseconds(10))
        }
    }

    @Test func pendingWaitsObserveTheHistoryAfterAReset() async throws {
        let recorder = CallRecorder<String>()
        recorder.record("before")
        let waiting = Task { try await recorder.waitForCalls(2, timeout: .seconds(30)) }
        recorder.reset()
        #expect(recorder.callCount == 0)
        // One call before the reset and one after must not add up to two.
        recorder.record("first")
        recorder.record("second")
        #expect(try await waiting.value == ["first", "second"])
    }
}
