#if canImport(XCTest) && (os(macOS) || os(iOS) || os(tvOS) || os(visionOS))
    import Foundation
    import Testing

    @testable import TestCommonsXCUI

    /// The slicing behind `waitAnsweringSystemPrompts`, with a scripted condition and answerer.
    @MainActor
    struct SystemPromptAnsweringTests {
        /// Records the slices the condition was given and the answer calls, in order.
        @MainActor final class Script {
            var events: [String] = []
            var conditionResults: [Bool]
            var answerResults: [Bool]

            init(conditions: [Bool], answers: [Bool] = []) {
                conditionResults = conditions
                answerResults = answers
            }

            func condition(_ slice: TimeInterval) -> Bool {
                events.append("wait \(slice)")
                return conditionResults.isEmpty ? false : conditionResults.removeFirst()
            }

            func answer(_ onlyWhileOwnerRuns: Bool) -> Bool {
                events.append(onlyWhileOwnerRuns ? "answer if owner runs" : "answer")
                return answerResults.isEmpty ? false : answerResults.removeFirst()
            }

            func run(timeout: TimeInterval, lookFirst: Bool = false) -> Bool {
                waitAnswering(
                    timeout: timeout, lookFirst: lookFirst, answer: { self.answer($0) },
                    condition: { self.condition($0) })
            }
        }

        @Test func aConditionThatHoldsAtOnceNeverLooksForAPrompt() {
            let script = Script(conditions: [true])
            #expect(script.run(timeout: 10))
            #expect(script.events == ["wait 2.0"])
        }

        @Test func anAnsweredPromptGivesTheConditionTheWholeTimeoutAgain() {
            let script = Script(conditions: [false, true], answers: [true])
            #expect(script.run(timeout: 10))
            #expect(script.events == ["wait 2.0", "answer", "wait 10.0"])
        }

        @Test func anEarlyAnswerIsTheOnlyOneWhenTheConditionStillFails() {
            let script = Script(conditions: [false, false], answers: [true])
            #expect(!script.run(timeout: 10))
            #expect(script.events == ["wait 2.0", "answer", "wait 10.0"])
        }

        @Test func withoutAPromptTheConditionGetsTheRestOfTheTimeout() {
            let script = Script(conditions: [false, true], answers: [false])
            #expect(script.run(timeout: 10))
            #expect(script.events == ["wait 2.0", "answer", "wait 8.0"])
        }

        @Test func aPromptThatAppearsLateIsAnsweredOnceMore() {
            let script = Script(conditions: [false, false, true], answers: [false, true])
            #expect(script.run(timeout: 10))
            #expect(script.events == ["wait 2.0", "answer", "wait 8.0", "answer", "wait 10.0"])
        }

        @Test func anUnmetConditionFailsAfterTwoAnswerAttempts() {
            let script = Script(conditions: [false, false], answers: [false, false])
            #expect(!script.run(timeout: 10))
            #expect(script.events == ["wait 2.0", "answer", "wait 8.0", "answer"])
        }

        @Test func waitsOfTwoSecondsOrLessHaveHadTheirBudgetAfterTheFirstLook() {
            for timeout in [0.0, 1.5, 2.0] {
                let script = Script(conditions: [false], answers: [false])
                #expect(!script.run(timeout: timeout))
                #expect(script.events == ["wait \(timeout)", "answer"])
            }
        }

        @Test func aWaitJustOverTwoSecondsLooksAgainForTheRemainder() {
            let script = Script(conditions: [false, false], answers: [false, false])
            #expect(!script.run(timeout: 2.5))
            #expect(script.events == ["wait 2.0", "answer", "wait 0.5", "answer"])
        }

        @Test func lookingFirstAnswersOnlyWhileTheOwnerRunsAndThenWaitsTheWholeTimeout() {
            let script = Script(conditions: [true], answers: [true])
            #expect(script.run(timeout: 10, lookFirst: true))
            #expect(script.events == ["answer if owner runs", "wait 10.0"])
        }

        @Test func lookingFirstWithNoPromptKeepsTheShortFirstLook() {
            let script = Script(conditions: [true], answers: [false])
            #expect(script.run(timeout: 10, lookFirst: true))
            #expect(script.events == ["answer if owner runs", "wait 2.0"])
        }

        @Test func lookingFirstThenFailingAnswersOnceMoreAtMost() {
            let script = Script(conditions: [false, false], answers: [true, true])
            #expect(!script.run(timeout: 10, lookFirst: true))
            #expect(script.events == ["answer if owner runs", "wait 10.0", "answer", "wait 10.0"])
        }

        @Test func lookingFirstThenFailingWithoutAPromptStops() {
            let script = Script(conditions: [false], answers: [true, false])
            #expect(!script.run(timeout: 10, lookFirst: true))
            #expect(script.events == ["answer if owner runs", "wait 10.0", "answer"])
        }
    }
#endif
