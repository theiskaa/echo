import EchoTestClock
import EchoTestSupport
import Synchronization
import Testing

@testable import EchoLink

struct ShieldedReceiveTests {
  @Test(
    "a cancelled caller returns at once, while its receive runs on, never cancelled, to its own end",
    .timeLimit(.minutes(1))
  )
  func callerReturns() async {
    let clock = ManualClock()
    let pending = PendingReceive()
    let shield = ShieldedReceive(ending: Ending(), pause: { try await clock.sleep(for: $0) })
    let caller = Task {
      try await shield.receive(pending.receive)
    }
    await eventually { pending.isWaiting }
    caller.cancel()
    await #expect(throws: LinkError.closed) {
      try await caller.value
    }
    #expect(pending.cancels == 0)
    pending.answer(7)
    await eventually { pending.isDone }
    #expect(pending.cancels == 0)
  }

  @Test(
    "a receive given up on as its connection ends is never cut, and ends as Network fails it",
    .timeLimit(.minutes(1))
  )
  func connectionEnded() async {
    let clock = ManualClock()
    let ending = Ending()
    let pending = PendingReceive()
    let shield = ShieldedReceive(ending: ending, pause: { try await clock.sleep(for: $0) })
    let caller = Task {
      try await shield.receive(pending.receive)
    }
    await eventually { pending.isWaiting }
    ending.finish()
    caller.cancel()
    _ = try? await caller.value
    clock.advance(by: ShieldedReceive.settling)
    await settle()
    #expect(pending.cancels == 0)
    pending.fail()
    await eventually { pending.isDone }
    #expect(pending.cancels == 0)
  }

  @Test("a receive given up on while its connection stays up is cut once, a moment later", .timeLimit(.minutes(1)))
  func cutWhileUp() async {
    let clock = ManualClock()
    let pending = PendingReceive()
    let shield = ShieldedReceive(ending: Ending(), pause: { try await clock.sleep(for: $0) })
    let caller = Task {
      try await shield.receive(pending.receive)
    }
    await eventually { pending.isWaiting }
    caller.cancel()
    _ = try? await caller.value
    await clock.until(asleep: ShieldedReceive.settling)
    #expect(pending.cancels == 0)
    clock.advance(by: ShieldedReceive.settling)
    await eventually { pending.isDone }
    #expect(pending.cancels == 1)
  }

  @Test("a receive its connection ends during the moment it waits is left alone", .timeLimit(.minutes(1)))
  func endedWhileSettling() async {
    let clock = ManualClock()
    let ending = Ending()
    let pending = PendingReceive()
    let shield = ShieldedReceive(ending: ending, pause: { try await clock.sleep(for: $0) })
    let caller = Task {
      try await shield.receive(pending.receive)
    }
    await eventually { pending.isWaiting }
    caller.cancel()
    _ = try? await caller.value
    await clock.until(asleep: ShieldedReceive.settling)
    ending.finish()
    await eventually { clock.sleeping == 0 }
    clock.advance(by: ShieldedReceive.settling)
    await settle()
    #expect(pending.cancels == 0)
    pending.fail()
    await eventually { pending.isDone }
  }

  @Test("a caller cancelled before it asks starts no receive", .timeLimit(.minutes(1)))
  func cancelledFirst() async {
    let pending = PendingReceive()
    let shield = ShieldedReceive(ending: Ending(), pause: ManualClock.never)
    let caller = Task {
      withUnsafeCurrentTask { $0?.cancel() }
      return try await shield.receive(pending.receive)
    }
    await #expect(throws: LinkError.closed) {
      try await caller.value
    }
    await settle()
    #expect(!pending.wasAsked)
  }

  @Test("what a receive hands back, or its failure as closed, reaches the caller", .timeLimit(.minutes(1)))
  func answers() async throws {
    let shield = ShieldedReceive(ending: Ending(), pause: ManualClock.never)
    let pending = PendingReceive()
    let answering = Task {
      try await shield.receive(pending.receive)
    }
    await eventually { pending.isWaiting }
    pending.answer(3)
    #expect(try await answering.value == 3)
    let failing = PendingReceive()
    let failed = Task {
      try await shield.receive(failing.receive)
    }
    await eventually { failing.isWaiting }
    failing.fail()
    await #expect(throws: LinkError.closed) {
      try await failed.value
    }
  }

  @Test("a plain receive is cancelled with its caller, as Network's own is", .timeLimit(.minutes(1)))
  func plain() async {
    let pending = PendingReceive()
    let caller = Task {
      try await ShieldedReceive.plain.receive(pending.receive)
    }
    await eventually { pending.isWaiting }
    caller.cancel()
    await #expect(throws: LinkError.closed) {
      try await caller.value
    }
    #expect(pending.cancels == 1)
  }

  // A stream's receive as Network runs it: waiting until answered or failed, and cancelling it cancels the stream,
  // which is counted here, as on a connection that is failing it stops the process.
  private final class PendingReceive: Sendable {
    private struct State {
      var waiting: CheckedContinuation<UInt8, any Error>?
      var asked = false
      var done = false
      var cancels = 0
    }

    private let state = Mutex(State())

    var isWaiting: Bool {
      state.withLock { $0.waiting != nil }
    }

    var wasAsked: Bool {
      state.withLock { $0.asked }
    }

    var isDone: Bool {
      state.withLock { $0.done }
    }

    var cancels: Int {
      state.withLock { $0.cancels }
    }

    @Sendable
    func receive() async throws -> UInt8 {
      try await withTaskCancellationHandler {
        try await withCheckedThrowingContinuation { (waiting: CheckedContinuation<UInt8, any Error>) in
          let cancelled = state.withLock { state in
            state.asked = true
            guard !Task.isCancelled else {
              state.cancels += 1
              state.done = true
              return true
            }
            state.waiting = waiting
            return false
          }
          if cancelled {
            waiting.resume(throwing: CancellationError())
          }
        }
      } onCancel: {
        let waiting = state.withLock { state in
          state.cancels += 1
          state.done = true
          return state.waiting.take()
        }
        waiting?.resume(throwing: CancellationError())
      }
    }

    func answer(_ byte: UInt8) {
      let waiting = state.withLock { state in
        state.done = true
        return state.waiting.take()
      }
      waiting?.resume(returning: byte)
    }

    func fail() {
      let waiting = state.withLock { state in
        state.done = true
        return state.waiting.take()
      }
      waiting?.resume(throwing: CancellationError())
    }
  }
}
