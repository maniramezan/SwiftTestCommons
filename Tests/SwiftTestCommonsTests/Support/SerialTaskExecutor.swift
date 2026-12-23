import Dispatch

/// Runs its tasks one at a time in the order they become ready, so a test can observe the order
/// in which suspended tasks were resumed.
final class SerialTaskExecutor: TaskExecutor {
    private let queue = DispatchQueue(label: "SwiftTestCommonsTests.SerialTaskExecutor")

    func enqueue(_ job: consuming ExecutorJob) {
        let job = UnownedJob(job)
        queue.async { job.runSynchronously(on: self.asUnownedTaskExecutor()) }
    }
}
