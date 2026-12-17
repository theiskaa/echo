import EchoTestSupport
import Synchronization
import Testing

@testable import EchoLink

struct ShieldedReceiveTests {
  @Test("a cancelled caller returns at once, while its receive runs on", .timeLimit(.minutes(1)))
  func callerReturns() async {
    let stream = FakeStream()
    let shield = Self.shield()
    let caller = Task {
      try await shield.receive(on: stream) { try await $0.receive() }
    }
    await eventually { stream.isWaiting }
    caller.cancel()
    await #expect(throws: LinkError.closed) {
      try await caller.value
    }
    #expect(stream.isWaiting)
    #expect(stream.cancels == 0)
  }

  @Test(
    "a receive given up on is never cancelled, so nothing can cut into a connection Network is ending",
    .timeLimit(.minutes(1))
  )
  func neverCut() async {
    let stream = FakeStream()
    await Self.giveUp(on: stream, with: Self.shield())
    await settle(turns: 10_000)
    #expect(stream.cancels == 0)
    stream.fail()
    await settle()
    #expect(stream.cancels == 0)
  }

  @Test(
    "a chunk that comes after its reader gave up is read, and the stream is read and dropped to its end",
    .timeLimit(.minutes(1))
  )
  func lateChunkDrained() async {
    let stream = FakeStream()
    await Self.giveUp(on: stream, with: Self.shield())
    stream.answer(ended: false)
    await eventually { stream.receives == 2 && stream.isWaiting }
    stream.answer(ended: false)
    await eventually { stream.receives == 3 && stream.isWaiting }
    stream.answer(ended: true)
    await settle()
    #expect(stream.receives == 3)
    #expect(!stream.isWaiting)
    #expect(stream.cancels == 0)
  }

  @Test("a receive given up on that then fails reads its stream no more", .timeLimit(.minutes(1)))
  func failedStops() async {
    let stream = FakeStream()
    await Self.giveUp(on: stream, with: Self.shield())
    stream.fail()
    await settle()
    #expect(stream.receives == 1)
    #expect(!stream.isWaiting)
  }

  @Test("a stream whose reader gave up is read by no one else", .timeLimit(.minutes(1)))
  func oneReader() async throws {
    let stream = FakeStream()
    let shield = Self.shield()
    await Self.giveUp(on: stream, with: shield)
    await #expect(throws: LinkError.closed) {
      try await shield.receive(on: stream) { try await $0.receive() }
    }
    #expect(stream.receives == 1)
    let other = FakeStream()
    let reading = Task {
      try await shield.receive(on: other) { try await $0.receive() }
    }
    await eventually { other.isWaiting }
    other.answer(ended: false)
    #expect(try await reading.value == false)
  }

  @Test(
    "a stream read to its end after its reader gave up weighs while that lasts, and nothing once it ended",
    .timeLimit(.minutes(1))
  )
  func weighed() async {
    let kept = KeptParts(most: .max, forGood: true)
    let stream = FakeStream()
    await Self.giveUp(on: stream, with: Self.shield(kept))
    #expect(kept.bytes == EndedConnections.draining)
    stream.answer(ended: true)
    await eventually { kept.bytes == 0 }
    let full = KeptParts(most: EndedConnections.draining - 1, forGood: true)
    let never = FakeStream()
    await Self.giveUp(on: never, with: Self.shield(full))
    #expect(full.filled.hasEnded)
  }

  @Test("a caller cancelled before it asks starts no receive", .timeLimit(.minutes(1)))
  func cancelledFirst() async {
    let stream = FakeStream()
    let shield = Self.shield()
    let caller = Task {
      withUnsafeCurrentTask { $0?.cancel() }
      return try await shield.receive(on: stream) { try await $0.receive() }
    }
    await #expect(throws: LinkError.closed) {
      try await caller.value
    }
    await settle()
    #expect(stream.receives == 0)
  }

  @Test("what a receive hands back, or its failure as closed, reaches the caller", .timeLimit(.minutes(1)))
  func answers() async throws {
    let shield = Self.shield()
    let stream = FakeStream()
    let answering = Task {
      try await shield.receive(on: stream) { try await $0.receive() }
    }
    await eventually { stream.isWaiting }
    stream.answer(ended: true)
    #expect(try await answering.value == true)
    let failing = FakeStream()
    let failed = Task {
      try await shield.receive(on: failing) { try await $0.receive() }
    }
    await eventually { failing.isWaiting }
    failing.fail()
    await #expect(throws: LinkError.closed) {
      try await failed.value
    }
  }

  @Test("a plain receive is cancelled with its caller, as Network's own is", .timeLimit(.minutes(1)))
  func plain() async {
    let stream = FakeStream()
    let caller = Task {
      try await ShieldedReceive<FakeStream>.plain.receive(on: stream) { try await $0.receive() }
    }
    await eventually { stream.isWaiting }
    caller.cancel()
    await #expect(throws: LinkError.closed) {
      try await caller.value
    }
    #expect(stream.cancels == 1)
  }

  private static func shield(_ kept: KeptParts = KeptParts(most: .max, forGood: true)) -> ShieldedReceive<FakeStream> {
    ShieldedReceive(kept: kept) { try await $0.receive() }
  }

  // A receive asked for on `stream`, then given up on while it waits.
  private static func giveUp(on stream: FakeStream, with shield: ShieldedReceive<FakeStream>) async {
    let caller = Task {
      try await shield.receive(on: stream) { try await $0.receive() }
    }
    await eventually { stream.isWaiting }
    caller.cancel()
    _ = try? await caller.value
  }

  // A stream whose receives wait until answered or failed, each saying whether the stream ended; once it ended, one
  // answers at once, as a stream that ended hands back what it had. Cancelling one cancels the stream, as Network does,
  // which is counted here, as on a connection being torn down it stops the process.
  private final class FakeStream: Sendable {
    private struct State {
      var waiting: CheckedContinuation<Bool, any Error>?
      var ended = false
      var receives = 0
      var cancels = 0
    }

    private let state = Mutex(State())

    var isWaiting: Bool {
      state.withLock { $0.waiting != nil }
    }

    var receives: Int {
      state.withLock { $0.receives }
    }

    var cancels: Int {
      state.withLock { $0.cancels }
    }

    func receive() async throws -> Bool {
      try await withTaskCancellationHandler {
        try await withCheckedThrowingContinuation { (waiting: CheckedContinuation<Bool, any Error>) in
          let answer = state.withLock { state -> Result<Bool, CancellationError>? in
            state.receives += 1
            guard !Task.isCancelled else {
              state.cancels += 1
              return .failure(CancellationError())
            }
            guard !state.ended else {
              return .success(true)
            }
            state.waiting = waiting
            return nil
          }
          if let answer {
            waiting.resume(with: answer)
          }
        }
      } onCancel: {
        let waiting = state.withLock { state in
          state.cancels += 1
          return state.waiting.take()
        }
        waiting?.resume(throwing: CancellationError())
      }
    }

    func answer(ended: Bool) {
      let waiting = state.withLock { state in
        state.ended = ended
        return state.waiting.take()
      }
      waiting?.resume(returning: ended)
    }

    func fail() {
      let waiting = state.withLock { $0.waiting.take() }
      waiting?.resume(throwing: CancellationError())
    }
  }
}
