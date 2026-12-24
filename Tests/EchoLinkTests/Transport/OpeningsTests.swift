import EchoTestClock
import EchoTestSupport
import Testing

@testable import EchoLink

/// What the channels opening on a connection hold it up for, and what a cancelled caller changes.
@Suite(.timeLimit(.minutes(1)))
struct OpeningsTests {
  @Test("a connection that is to end waits for every channel opening on it, one that fails too, and opens no other")
  func endWaits() async throws {
    let openings = Openings(pause: ManualClock.never)
    let begun = Told<Int>()
    let (held, release) = AsyncStream<Void>.makeStream()
    let (failing, fail) = AsyncStream<Void>.makeStream()
    async let channel = openings.open {
      begun.record(7)
      for await _ in held {}
      return 7
    }
    async let failed: Int? = try? openings.open {
      begun.record(8)
      for await _ in failing {}
      throw LinkError.notOpened
    }
    await begun.until { begun.all.count == 2 }
    openings.close()
    await #expect(throws: LinkError.closed) {
      try await openings.open { 9 }
    }
    release.finish()
    #expect(try await channel == 7)
    #expect(!openings.over.hasEnded)
    fail.finish()
    #expect(await failed == nil)
    #expect(openings.over.hasEnded)
  }

  @Test("an opening whose caller is cancelled has a second to come back before it is cancelled too")
  func callerCancelled() async {
    let clock = ManualClock()
    let start = clock.now
    let openings = Openings { try await clock.sleep(for: $0) }
    let begun = Told<Bool>()
    let cancelled = Told<ManualClock.Instant>()
    // Unstructured: a caller of its own, cancelled here and waited for.
    let caller = Task {
      try? await openings.open {
        begun.record(true)
        try await withTaskCancellationHandler {
          try await ManualClock.never(.seconds(1))
        } onCancel: {
          cancelled.record(clock.now)
        }
      }
    }
    await begun.until { !begun.all.isEmpty }
    caller.cancel()
    await clock.until(asleep: Openings.grace)
    clock.advance(by: Openings.grace)
    await caller.value
    #expect(cancelled.all == [start.advanced(by: Openings.grace)])
  }

  @Test("a caller cancelled already opens nothing, so its connection may end at once")
  func cancelledBefore() async {
    let openings = Openings(pause: ManualClock.never)
    let begun = Told<Bool>()
    await withTaskGroup(of: Void.self) { group in
      group.cancelAll()
      group.addTask {
        try? await openings.open { begun.record(true) }
      }
    }
    openings.close()
    #expect(begun.all.isEmpty)
    #expect(openings.over.hasEnded)
  }
}
