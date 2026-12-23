import Foundation
import Testing
import SwiftTestCommons

struct TestValueBoxTests {
    @Test func `a value can be read, replaced, and modified in place`() {
        let box = TestValueBox(["first"])
        #expect(box.get() == ["first"])
        box.set([])
        let count = box.withValue { values in
            values.append("second")
            return values.count
        }
        #expect(count == 1)
        #expect(box.get() == ["second"])
    }

    @Test func `a throwing mutation keeps its changes and leaves the box usable`() {
        let box = TestValueBox(0)
        #expect(throws: TestError()) {
            try box.withValue { value in
                value = 1
                throw TestError()
            }
        }
        // Mutations before an error persist, but subsequent calls can still acquire the lock.
        #expect(box.get() == 1)
        box.set(2)
        #expect(box.get() == 2)
    }

    @Test func `concurrent modifications lose no updates`() async {
        let box = TestValueBox(0)
        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<100 {
                group.addTask {
                    for _ in 0..<100 {
                        box.withValue { $0 += 1 }
                    }
                }
            }
        }
        #expect(box.get() == 10_000)
    }

    @Test func `waiting returns when the value matches and otherwise times out with the last value`() async throws {
        let box = TestValueBox(0)
        let waiting = Task { try await box.waitForValue(timeout: .seconds(30)) { $0 >= 2 } }
        box.set(1)
        box.withValue { $0 += 1 }
        #expect(try await waiting.value == 2)
        await #expect(throws: ObservationTimeout(lastObservation: 2)) {
            try await box.waitForValue(timeout: .milliseconds(10)) { $0 > 2 }
        }
    }
}
