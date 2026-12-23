import Foundation
import Testing

@testable import SwiftTestCommons

struct ObserveStreamTests {
    @Test func `a stream that stalls past the deadline returns the values received so far`() async throws {
        let clock = ManualClock()
        let consumedFirst = AsyncGate()
        let produced = TestValueBox(0)
        // Yields one value, then stalls until the observation cancels it.
        let stream = AsyncStream<Int> {
            let count = produced.withValue { count in
                count += 1
                return count
            }
            if count == 1 { return 1 }
            consumedFirst.open()
            try? await Task.sleep(for: .seconds(3600))
            return nil
        }
        let observing = Task {
            try await observeStream(stream, on: clock, maxCount: 2, timeout: .seconds(1), until: { _ in false })
        }
        // The consumer asks for a second value only after it collected the first.
        try await consumedFirst.wait()
        try await clock.waitForSleepers(1)
        clock.advance(by: .seconds(1))
        let result = try await observing.value
        #expect(result == StreamObservation(values: [1], end: .timedOut))
    }

    @Test func `observations are equal only when their values and end reason match`() {
        let observation = StreamObservation(values: [1, 2], end: .matched)
        #expect(observation == StreamObservation(values: [1, 2], end: .matched))
        #expect(observation != StreamObservation(values: [1, 2], end: .limitReached))
        #expect(observation != StreamObservation(values: [1], end: .matched))
        #expect(Set([observation, observation]).count == 1)
        #expect(StreamObservation<Int>.End.allCases == [.matched, .limitReached, .finished, .timedOut])
    }

    @Test func `a custom sendable async sequence can be observed until it finishes`() async throws {
        struct Countdown: AsyncSequence, Sendable {
            struct AsyncIterator: AsyncIteratorProtocol {
                var remaining: Int
                mutating func next() async -> Int? {
                    guard remaining > 0 else { return nil }
                    defer { remaining -= 1 }
                    return remaining
                }
            }
            func makeAsyncIterator() -> AsyncIterator { AsyncIterator(remaining: 3) }
        }
        let result = try await observeStream(Countdown(), maxCount: 5, timeout: .seconds(2))
        #expect(result.values == [3, 2, 1])
        #expect(result.end == .finished)
    }

    @Test func `the end reason tells finishing, reaching the limit, and matching apart`() async throws {
        func stream() -> AsyncStream<Int> {
            AsyncStream {
                $0.yield(1); $0.yield(2); $0.finish()
            }
        }
        let finished = try await observeStream(stream(), maxCount: 3, timeout: .seconds(2))
        #expect(finished.end == .finished)
        let limited = try await observeStream(stream(), maxCount: 1, timeout: .seconds(2))
        #expect(limited.values == [1])
        #expect(limited.end == .limitReached)
        let matched = try await observeStream(stream(), maxCount: 3, timeout: .seconds(2), until: { $0 == 2 })
        #expect(matched.values == [1, 2])
        #expect(matched.end == .matched)
    }

    @Test func `an error thrown by the stream propagates to the caller`() async {
        let stream = AsyncThrowingStream<Int, any Error> { $0.finish(throwing: TestError()) }
        await #expect(throws: TestError()) {
            try await observeStream(stream, maxCount: 1, timeout: .seconds(2))
        }
    }

    @Test func `a throwing stream is collected up to the maximum count`() async throws {
        let stream = AsyncThrowingStream<Int, any Error> {
            $0.yield(1); $0.yield(2); $0.finish()
        }
        let result = try await observeStream(stream, maxCount: 1, timeout: .seconds(2))
        #expect(result.values == [1])
        #expect(result.end == .limitReached)
    }

    @Test func `timing out finishes the source stream but reaching the limit does not`() async throws {
        let (stream, continuation) = AsyncStream<Int>.makeStream()
        defer { continuation.finish() }
        continuation.yield(1)
        #expect(try await observeStream(stream, maxCount: 1, timeout: .seconds(2)).end == .limitReached)
        continuation.yield(2)
        #expect(try await observeStream(stream, maxCount: 1, timeout: .seconds(2)).values == [2])
        #expect(try await observeStream(stream, maxCount: 1, timeout: .milliseconds(20)).end == .timedOut)
        continuation.yield(3)
        let afterTimeout = try await observeStream(stream, maxCount: 1, timeout: .seconds(2))
        #expect(afterTimeout.values.isEmpty)
        #expect(afterTimeout.end == .finished)
    }

    @Test func `a zero count or zero timeout consumes no values`() async throws {
        let (stream, continuation) = AsyncStream<Int>.makeStream()
        defer { continuation.finish() }
        continuation.yield(1)
        #expect(try await observeStream(stream, maxCount: 0, timeout: .seconds(2)).end == .limitReached)
        let timedOut = try await observeStream(stream, maxCount: 1, timeout: .zero)
        #expect(timedOut.values.isEmpty)
        #expect(timedOut.end == .timedOut)
        #expect(try await observeStream(stream, maxCount: 1, timeout: .seconds(2)).values == [1])
    }

    @Test func `cancelling an observation of a silent stream throws a cancellation error`() async {
        let (stream, continuation) = AsyncStream<Int>.makeStream()
        defer { continuation.finish() }
        let task = Task { try await observeStream(stream, maxCount: 1, timeout: .seconds(60)) }
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
    }
}
