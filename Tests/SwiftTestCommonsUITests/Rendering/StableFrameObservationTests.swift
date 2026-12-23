#if HOSTING
    import Foundation
    import Testing

    @testable import SwiftTestCommonsUI

    extension RenderingTests {
        @MainActor
        struct StableFrameObservationTests {
            private struct PauseFailure: Error {}

            /// Plays back captures and advances a fake clock by exactly the pauses requested.
            private final class Script {
                private(set) var now = ContinuousClock.now
                private(set) var samples = 0
                private(set) var pauses: [Duration] = []
                private let captures: [Result<UInt8, RenderingError>]

                /// The last capture repeats for as long as the wait keeps sampling.
                init(_ captures: Result<UInt8, RenderingError>...) {
                    self.captures = captures
                }

                func pause(until instant: ContinuousClock.Instant) {
                    pauses.append(now.duration(to: instant))
                    now = instant
                }

                func capture(into storage: inout RenderedFrame?) throws(RenderingError) {
                    let index = min(samples, captures.count - 1)
                    samples += 1
                    let level = try captures[index].get()
                    storage = Self.frame(level)
                }

                static func frame(_ level: UInt8) -> RenderedFrame {
                    RenderedFrame(pixelData: Data(repeating: level, count: 4), pixelWidth: 1, pixelHeight: 1)
                }
            }

            private func observe(
                _ script: Script, timeout: Duration = .seconds(1), minFrames: Int = 1, requiredStableFrames: Int = 3
            ) throws -> RenderedFrame {
                try observeStableFrame(
                    timing: StableFrameTiming(
                        timeout: timeout, minFrames: minFrames, requiredStableFrames: requiredStableFrames,
                        pollInterval: .milliseconds(10)),
                    now: { script.now }, pause: { script.pause(until: $0) }, capture: script.capture)
            }

            @Test func `identical frames succeed after the required count`() throws {
                let script = Script(.success(1))
                #expect(try observe(script) == Script.frame(1))
                #expect(script.samples == 3)
                #expect(script.pauses == [.milliseconds(10), .milliseconds(10)])
            }

            @Test func `a larger minimum frame count delays success`() throws {
                let script = Script(.success(1))
                _ = try observe(script, minFrames: 6, requiredStableFrames: 2)
                #expect(script.samples == 6)
            }

            @Test func `a changed frame restarts the stable count`() throws {
                let script = Script(.success(1), .success(1), .success(2))
                #expect(try observe(script) == Script.frame(2))
                #expect(script.samples == 5)
            }

            @Test func `a failed capture restarts the stable count`() throws {
                let script = Script(.success(1), .success(1), .failure(.notDrawn), .success(1))
                #expect(try observe(script) == Script.frame(1))
                #expect(script.samples == 6)
            }

            @Test func `a zero timeout takes one sample without pausing`() throws {
                let stable = Script(.success(1))
                #expect(try observe(stable, timeout: .zero, requiredStableFrames: 1) == Script.frame(1))
                #expect(stable.samples == 1)
                let undecided = Script(.success(1))
                #expect(throws: RenderingError.unstable) { try observe(undecided, timeout: .zero) }
                #expect(undecided.samples == 1)
                #expect(undecided.pauses.isEmpty)
            }

            @Test func `the last pause is shortened so the final sample lands on the deadline`() {
                let script = Script(.success(1))
                #expect(throws: RenderingError.unstable) {
                    try observe(script, timeout: .milliseconds(25), requiredStableFrames: 9)
                }
                #expect(script.pauses == [.milliseconds(10), .milliseconds(10), .milliseconds(5)])
                #expect(script.samples == 4)
            }

            @Test func `the deadline reports a failed last capture, or unstable when it succeeded`() {
                let failing = Script(.success(1), .failure(.notDrawn))
                #expect(throws: RenderingError.notDrawn) { try observe(failing, timeout: .milliseconds(20)) }
                let recovered = Script(.failure(.notDrawn), .failure(.notDrawn), .success(1))
                #expect(throws: RenderingError.unstable) { try observe(recovered, timeout: .milliseconds(20)) }
            }

            @Test func `a closed host ends the wait at once`() {
                let script = Script(.success(1), .failure(.closed))
                #expect(throws: RenderingError.closed) { try observe(script) }
                #expect(script.samples == 2)
            }

            @Test func `the suspending wait counts samples and pauses like the synchronous one`() async throws {
                let script = Script(.success(1), .success(2))
                let timing = StableFrameTiming(
                    timeout: .seconds(1), minFrames: 1, requiredStableFrames: 3, pollInterval: .milliseconds(10))
                let frame = try await observeStableFrame(
                    timing: timing, now: { script.now },
                    pause: { (instant: ContinuousClock.Instant) async throws in script.pause(until: instant) },
                    capture: script.capture)
                #expect(frame == Script.frame(2))
                #expect(script.samples == 4)
                #expect(script.pauses.count == 3)
            }

            @Test func `cancelling the task ends the suspending wait`() async {
                let script = Script(.success(1))
                let task = Task {
                    try await observeStableFrame(
                        timing: StableFrameTiming(
                            timeout: .seconds(60), minFrames: 1, requiredStableFrames: .max,
                            pollInterval: .seconds(30)),
                        capture: script.capture)
                }
                task.cancel()
                await #expect(throws: CancellationError.self) { try await task.value }
            }

            @Test func `pumping a busy run loop lasts until the requested instant`() {
                let busy = Timer(timeInterval: 0.001, repeats: true) { _ in
                    RunLoop.main.perform {}
                }
                RunLoop.main.add(busy, forMode: .default)
                defer { busy.invalidate() }
                let start = ContinuousClock.now
                pumpMainRunLoop(until: start.advanced(by: .milliseconds(50)))
                #expect(start.duration(to: .now) >= .milliseconds(50))
            }
        }
    }
#endif
