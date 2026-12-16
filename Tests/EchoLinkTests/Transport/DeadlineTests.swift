import Dispatch
import EchoTestClock
import EchoTestSupport
import Synchronization
import Testing

@testable import EchoLink

struct DeadlineTests {
  @Test("work that never stops, even when cancelled, still fails at the limit")
  func limit() async {
    let clock = ManualClock()
    // The work's wait, kept so it can end after the check: work that never stops, until the test lets it.
    let held = Mutex<CheckedContinuation<Void, Never>?>(nil)
    async let result = Result { () async throws(LinkError) -> Int in
      try await withDeadline(
        .seconds(2),
        failure: .unreachable("work"),
        pause: { try await clock.sleep(for: $0) }
      ) { () async throws(LinkError) in
        // Ignores cancellation, as a dial to a Mac that never answers may.
        await withCheckedContinuation { wait in held.withLock { $0 = wait } }
        return 1
      }
    }
    await eventually { clock.sleeping > 0 }
    clock.advance(by: .seconds(2))
    let outcome = await result
    #expect(throws: LinkError.unreachable("work")) { try outcome.get() }
    await eventually { held.withLock { $0 != nil } }
    held.withLock { $0?.resume() }
  }

  @Test("cancelled, work that never stops fails at once as closed")
  func cancelled() async {
    // The work's wait, kept so it can end after the check: work that never stops, until the test lets it.
    let held = Mutex<CheckedContinuation<Void, Never>?>(nil)
    let dialling = Task { () -> Result<Int, LinkError> in
      await Result { () async throws(LinkError) -> Int in
        try await withDeadline(.seconds(5), failure: .unreachable("work"), pause: ManualClock.never) {
          () async throws(LinkError) in
          await withCheckedContinuation { wait in held.withLock { $0 = wait } }
          return 1
        }
      }
    }
    await eventually { held.withLock { $0 != nil } }
    dialling.cancel()
    let outcome = await dialling.value
    #expect(throws: LinkError.closed) { try outcome.get() }
    held.withLock { $0?.resume() }
  }

  @Test("work done in time returns its value")
  func inTime() async throws {
    let value = try await withDeadline(.seconds(5), failure: .closed, pause: ManualClock.never) {
      () async throws(LinkError) in 7
    }
    #expect(value == 7)
  }

  @Test("an early ending fails the work at once with its own error, before the time runs out")
  func endedEarly() async {
    let (early, end) = AsyncStream<LinkError>.makeStream()
    async let result = Result { () async throws(LinkError) -> Int in
      try await withDeadline(.seconds(5), failure: .unreachable("work"), endingOn: early, pause: ManualClock.never) {
        () async throws(LinkError) -> Int in
        try? await ManualClock.never(.seconds(60))
        return 1
      }
    }
    end.yield(.otherKey("work"))
    let outcome = await result
    #expect(throws: LinkError.otherKey("work")) { try outcome.get() }
  }

  // Something work holds, that says nothing but whether it is still held.
  private final class Held: Sendable {}

  @Test("work that wins holds nothing once the deadline returns, neither what it held nor its value")
  func winnerLetGo() async throws {
    weak var heldGone: Held?
    weak var valueGone: Held?
    do {
      let held = Held()
      heldGone = held
      let value = try await withDeadline(.seconds(5), failure: LinkError.closed, pause: ManualClock.never) {
        () async throws(LinkError) -> Held in
        _ = held
        return Held()
      }
      valueGone = value
    }
    #expect(heldGone == nil)
    #expect(valueGone == nil)
  }

  @Test("a caller cancelled before it waits is cancelled, even by work that would be done at once")
  func cancelledBefore() async {
    // Unstructured: a caller of its own, which cancels itself before it waits.
    let dialling = Task { () -> Result<Int, LinkError> in
      withUnsafeCurrentTask { $0?.cancel() }
      return await Result { () async throws(LinkError) -> Int in
        try await withDeadline(.seconds(5), failure: .unreachable("work"), pause: ManualClock.never) {
          () async throws(LinkError) in 1
        }
      }
    }
    let outcome = await dialling.value
    #expect(throws: LinkError.closed) { try outcome.get() }
  }

  @Test("work that wins is returned only once its task has stopped the timer that lost, however long that takes")
  func joinsWinner() async throws {
    // Shut until the test opens it: the timer's stopping, which the winning task does after it settled the race.
    let stopping = DispatchSemaphore(value: 0)
    let stopped = Mutex(false)
    let returned = Mutex(false)
    let (timing, timerSet) = AsyncStream<Void>.makeStream()
    let (cleaning, inStopping) = AsyncStream<Void>.makeStream()
    let pause: @Sendable (Duration) async throws -> Void = { limit in
      try await withTaskCancellationHandler {
        timerSet.yield()
        try await ManualClock.never(limit)
      } onCancel: {
        inStopping.yield()
        stopping.wait()
        stopped.withLock { $0 = true }
      }
    }
    async let result = Result { () async throws(LinkError) -> Bool in
      _ = try await withDeadline(.seconds(5), failure: LinkError.closed, pause: pause) {
        () async throws(LinkError) -> Int in
        for await _ in timing {
          break
        }
        return 1
      }
      returned.withLock { $0 = true }
      return stopped.withLock { $0 }
    }
    for await _ in cleaning {
      break
    }
    #expect(!returned.withLock { $0 })
    stopping.signal()
    let stoppedFirst = try await result.get()
    #expect(stoppedFirst)
  }
}
