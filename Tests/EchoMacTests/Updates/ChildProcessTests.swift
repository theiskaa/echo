import EchoTestClock
import EchoTestSupport
import Foundation
import Testing

@testable import EchoMac

struct ChildProcessTests {
  @Test("cancelling an update stops the tool it is waiting for", .timeLimit(.minutes(1)))
  func cancelStops() async {
    let running = Task {
      try await ChildProcess.run("/bin/sleep", ["600"], failing: .invalid, pause: ManualClock.never)
    }
    running.cancel()
    await #expect(throws: UpdateFailure.invalid) { try await running.value }
  }

  @Test("a tool that runs past its limit is stopped", .timeLimit(.minutes(1)))
  func limitStops() async {
    await #expect(throws: UpdateFailure.save) {
      try await ChildProcess.run("/bin/sleep", ["600"], failing: .save, pause: { _ in })
    }
  }

  @Test("a tool that ended just as its limit passed is not stopped after", .timeLimit(.minutes(1)))
  func endedAsTheLimitPassed() async throws {
    let asked = Told<Duration>()
    let over = Told<Void>()
    try await ChildProcess.run("/usr/bin/true", [], failing: .save, pause: Self.limitPassing(asked, over))
    // Whatever the run left waiting is over too.
    await over.until { [over] in !over.all.isEmpty }
    #expect(asked.all == [ChildProcess.limit])
  }

  @Test("cleanup that must finish runs to its end in a cancelled update", .timeLimit(.minutes(1)))
  func cleanupFinishes() async throws {
    // The tool waits for a line through a pipe, which the test writes only once the update is cancelled.
    let pipe = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    #expect(mkfifo(pipe.path, 0o600) == 0)
    defer { try? FileManager.default.removeItem(at: pipe) }
    let running = Task {
      try await ChildProcess.run(
        "/bin/sh",
        ["-c", "read line < \"$0\"", pipe.path],
        failing: .invalid,
        stopsWhenCancelled: false,
        pause: ManualClock.never
      )
    }
    running.cancel()
    // Opened both ways, the pipe never waits for its reader, and holds the line until the tool reads it.
    let writer = FileHandle(fileDescriptor: open(pipe.path, O_RDWR), closeOnDealloc: true)
    try writer.write(contentsOf: Data("go\n".utf8))
    try await running.value
    try writer.close()
  }

  @Test("a tool that can't start fails at once rather than waiting")
  func cantStart() async {
    await #expect(throws: UpdateFailure.save) {
      try await ChildProcess.run("/nonexistent/tool", [], failing: .save, pause: ManualClock.never)
    }
  }

  // Waits as a run of a tool asks: its limit, the first, ends without a word of its cancelling, as a sleep that
  // finished just as the tool ended does. A stopping gets no further than its first wait, so it never signals a
  // process. `over` is told once nothing holds these waits any more.
  private static func limitPassing(
    _ asked: Told<Duration>,
    _ over: Told<Void>
  ) -> @Sendable (Duration) async throws -> Void {
    let last = Last { over.record(()) }
    return { [last] time in
      _ = last
      asked.record(time)
      guard asked.all.count == 1 else {
        throw CancellationError()
      }
      let never = AsyncStream<Void> { _ in }
      for await _ in never {}
    }
  }

  // Says when the last to hold it has let it go.
  private final class Last: Sendable {
    private let gone: @Sendable () -> Void

    init(gone: @escaping @Sendable () -> Void) {
      self.gone = gone
    }

    deinit {
      gone()
    }
  }
}
