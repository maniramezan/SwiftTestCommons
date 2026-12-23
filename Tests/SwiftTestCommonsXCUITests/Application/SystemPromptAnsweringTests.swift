#if XCUI_AUTOMATION
    import SwiftTestCommons
    import Testing

    @testable import SwiftTestCommonsXCUI

    /// The slicing behind the waits that answer prompts, with a scripted condition and answerer.
    struct SystemPromptAnsweringTests {
        /// Records the slices the condition was given and the answer calls, in order.
        final class Script {
            var events: [String] = []
            let clock = SteppedClock()
            /// The time at which the condition begins to hold.
            var holdsAt: Duration?
            /// The times at which prompts appear, each covering the condition until it is answered.
            var prompts: [Duration] = []
            var answerCost: Duration = .zero

            func run(timeout: Duration, probe: Duration = .seconds(1), lookFirst: Bool = false) -> Bool {
                waitAnswering(
                    timeout: timeout, probeInterval: probe, lookFirst: lookFirst, clock: { self.clock.now },
                    answer: { self.answer($0) }, condition: { self.condition($0) })
            }

            private func condition(_ slice: Duration) -> Bool {
                events.append("wait \(slice.timeInterval)")
                let end = clock.elapsed + slice
                if let holdsAt {
                    let moment = max(holdsAt, clock.elapsed)
                    let isCovered = prompts.contains { $0 <= moment }
                    if moment <= end, !isCovered { return true }
                }
                clock.advance(by: slice)
                return false
            }

            private func answer(_ onlyWhileOwnerRuns: Bool) -> Bool {
                clock.advance(by: answerCost)
                guard let first = prompts.first, first <= clock.elapsed else {
                    events.append(onlyWhileOwnerRuns ? "look first" : "look")
                    return false
                }
                prompts.removeFirst()
                events.append("answer")
                return true
            }
        }

        @Test func `a condition that holds at once never looks for a prompt`() {
            let script = Script()
            script.holdsAt = .zero
            #expect(script.run(timeout: .seconds(10)))
            #expect(script.events == ["wait 1.0"])
        }

        @Test func `prompts are looked for after each slice until the deadline`() {
            let script = Script()
            #expect(!script.run(timeout: .milliseconds(2500)))
            #expect(script.events == ["wait 1.0", "look", "wait 1.0", "look", "wait 0.5", "look"])
            #expect(script.clock.elapsed == .milliseconds(2500))
        }

        @Test func `a prompt that appears late is answered within a probe`() {
            let script = Script()
            script.prompts = [.milliseconds(3200)]
            script.holdsAt = .milliseconds(3200)
            #expect(script.run(timeout: .seconds(10)))
            #expect(script.clock.elapsed == .seconds(4))
            #expect(script.events.suffix(2) == ["answer", "wait 1.0"])
        }

        @Test func `the first answer restarts the timeout and later ones do not`() {
            let script = Script()
            script.prompts = [.zero, .seconds(1), .seconds(2)]
            #expect(!script.run(timeout: .seconds(3)))
            #expect(script.clock.elapsed == .seconds(4))
            #expect(script.events.filter { $0 == "answer" }.count == 3)
        }

        @Test func `a prompt answered at the deadline after the restart gets one more look`() {
            let script = Script()
            script.prompts = [.zero, .seconds(2)]
            script.holdsAt = .seconds(2)
            #expect(script.run(timeout: .seconds(1)))
            #expect(script.events == ["wait 1.0", "answer", "wait 1.0", "answer", "wait 0.0"])
        }

        @Test func `a prompt that keeps returning cannot hold the wait up`() {
            let script = Script()
            script.prompts = Array(repeating: .zero, count: 100)
            #expect(!script.run(timeout: .seconds(3)))
            #expect(script.clock.elapsed == .seconds(4))
        }

        @Test func `a slow prompt look past the deadline still leaves a last look`() {
            let script = Script()
            script.answerCost = .seconds(5)
            script.holdsAt = .seconds(4)
            #expect(script.run(timeout: .seconds(3)))
            #expect(script.events == ["wait 1.0", "look", "wait 0.0"])
        }

        @Test func `looking first answers before the first slice and keeps the whole timeout`() {
            let script = Script()
            script.prompts = [.zero]
            script.answerCost = .seconds(2)
            #expect(!script.run(timeout: .seconds(1), lookFirst: true))
            #expect(script.events == ["answer", "wait 1.0", "look"])
            let without = Script()
            #expect(!without.run(timeout: .seconds(1), lookFirst: true))
            #expect(without.events == ["look first", "wait 1.0", "look"])
        }

        @Test func `the probe interval can be set`() {
            let script = Script()
            #expect(!script.run(timeout: .seconds(4), probe: .seconds(2)))
            #expect(script.events == ["wait 2.0", "look", "wait 2.0", "look"])
        }

        @MainActor
        @Test func `with no prompts the condition gets the whole timeout at once`() {
            var slices: [Duration] = []
            let met = waitAnswering([], timeout: .seconds(10), lookFirst: true, defaultApp: nil) {
                slices.append($0)
                return false
            }
            #expect(!met)
            #expect(slices == [.seconds(10)])
        }
    }
#endif
