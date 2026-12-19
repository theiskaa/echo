import Testing

@testable import EchoTestClock

struct ManualClockTests {
  @Test("a sleeper is known by how long it asked to sleep and until when, from the moment it sleeps")
  func registration() async {
    let clock = ManualClock()
    clock.advance(by: .seconds(1))
    let sleeper = Task { try await clock.sleep(for: .seconds(3)) }
    await clock.until(asleep: .seconds(3))
    await clock.until(asleepUntil: clock.now.advanced(by: .seconds(3)))
    #expect(clock.sleeping == 1)
    sleeper.cancel()
  }

  @Test("a sleeper is known to sleep until its deadline only until it is cancelled")
  func sleepsUntil() async {
    let clock = ManualClock()
    // Unstructured: the sleeper is cancelled while it sleeps, which only a task of its own allows.
    let sleeper = Task { try await clock.sleep(for: .seconds(3)) }
    let deadline = clock.now.advanced(by: .seconds(3))
    await clock.until(asleepUntil: deadline)
    #expect(clock.sleeps(until: deadline))
    #expect(!clock.sleeps(until: clock.now.advanced(by: .seconds(2))))
    sleeper.cancel()
    #expect(!clock.sleeps(until: deadline))
  }

  @Test("a sleeper wakes only once the clock reaches its deadline, however many steps that takes")
  func advancement() async throws {
    let clock = ManualClock()
    let sleeper = Task { try await clock.sleep(for: .seconds(3)) }
    await clock.until(asleep: .seconds(3))
    clock.advance(by: .seconds(2))
    #expect(clock.sleeping == 1)
    clock.advance(by: .seconds(1))
    try await sleeper.value
    #expect(clock.sleeping == 0)
    #expect(clock.now == ManualClock.Instant(offset: .seconds(3)))
  }

  @Test("sleepers with the same deadline all wake on the step that reaches it, and a later one sleeps on")
  func simultaneousDeadlines() async throws {
    let clock = ManualClock()
    let first = Task { try await clock.sleep(for: .seconds(2)) }
    let second = Task { try await clock.sleep(for: .seconds(2)) }
    let later = Task { try await clock.sleep(for: .seconds(5)) }
    await clock.until(asleep: .seconds(2), .seconds(2), .seconds(5))
    #expect(clock.sleeping == 3)
    clock.advance(by: .seconds(2))
    try await first.value
    try await second.value
    #expect(clock.sleeping == 1)
    later.cancel()
  }

  @Test("a sleeper cancelled before it sleeps throws at once and is never counted")
  func cancelledBefore() async {
    let clock = ManualClock()
    let sleeper = Task {
      withUnsafeCurrentTask { $0?.cancel() }
      try await clock.sleep(for: .seconds(1))
    }
    await #expect(throws: CancellationError.self) { try await sleeper.value }
    #expect(clock.sleeping == 0)
  }

  @Test("a sleeper cancelled while it sleeps throws, leaves the clock, and a step past its deadline wakes nobody")
  func cancelledAfter() async {
    let clock = ManualClock()
    let sleeper = Task { try await clock.sleep(for: .seconds(1)) }
    await clock.until(asleep: .seconds(1))
    sleeper.cancel()
    await #expect(throws: CancellationError.self) { try await sleeper.value }
    #expect(clock.sleeping == 0)
    clock.advance(by: .seconds(1))
    #expect(clock.sleeping == 0)
  }

  @Test("a wait that begins before the sleeper ends as it sleeps, and one for a deadline already past never sleeps")
  func lateRegistration() async throws {
    let clock = ManualClock()
    let waited = Task { await clock.until(asleep: .seconds(4)) }
    let sleeper = Task { try await clock.sleep(for: .seconds(4)) }
    await waited.value
    #expect(clock.sleeping == 1)
    clock.advance(by: .seconds(4))
    try await sleeper.value
    try await clock.sleep(until: clock.now, tolerance: nil)
    #expect(clock.sleeping == 0)
  }

  @Test("a wait for a sleeper that never sleeps fails the test where it waited once it is cancelled")
  func neverAsleep() async {
    let clock = ManualClock()
    let other = Task { try await clock.sleep(for: .seconds(1)) }
    await clock.until(asleep: .seconds(1))
    await withKnownIssue {
      let waited = Task { await clock.until(asleep: .seconds(2)) }
      waited.cancel()
      await waited.value
    }
    other.cancel()
  }

  @Test("sleepers on a clock let go as their tasks end leave nothing behind, and the clock still keeps time")
  func teardown() async {
    let clock = ManualClock()
    let lengths: [Duration] = [.seconds(1), .seconds(2), .seconds(3)]
    let sleepers = lengths.map { length in Task { try await clock.sleep(for: length) } }
    await clock.until(asleep: .seconds(1), .seconds(2), .seconds(3))
    for sleeper in sleepers {
      sleeper.cancel()
    }
    for sleeper in sleepers {
      _ = await sleeper.result
    }
    #expect(clock.sleeping == 0)
    clock.advance(by: .seconds(10))
    #expect(clock.now == ManualClock.Instant(offset: .seconds(10)))
  }

  @Test("a pause that nobody moves ends only as its task is cancelled")
  func never() async {
    let pause = Task { try await ManualClock.never(.seconds(1)) }
    pause.cancel()
    await #expect(throws: CancellationError.self) { try await pause.value }
  }
}
