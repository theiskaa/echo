import Dispatch

/// Where a task that reads a file for long runs: threads of their own, so the read holds none of the few every task
/// shares, which on a Mac or phone with few cores it could hold all of. A task run here is still a task, so it is
/// cancelled as any is.
final class LongReads: TaskExecutor {
  /// The one place every long read runs.
  static let shared = LongReads()

  private let queue = DispatchQueue(label: "dev.theiskaa.echo.long-reads", qos: .userInitiated, attributes: .concurrent)

  private init() {}

  func enqueue(_ job: consuming ExecutorJob) {
    let job = UnownedJob(job)
    queue.async {
      // Unsafe: the job runs once, here, on this executor, which lives as long as the process.
      unsafe job.runSynchronously(on: self.asUnownedTaskExecutor())
    }
  }
}
