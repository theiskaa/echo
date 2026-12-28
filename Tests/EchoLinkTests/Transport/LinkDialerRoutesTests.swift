import EchoTestClock
import EchoTestSupport
import Testing

@testable import EchoLink

@Suite(.timeLimit(.minutes(1)))
struct LinkDialerRoutesTests {
  private typealias Dial = @Sendable (String, Duration) async throws(LinkError) -> String

  // A dial that never connects: it waits until cancelled, then fails as a cancelled dial does.
  private static let hanging: Dial = { _, _ async throws(LinkError) in
    try? await ManualClock.never(.seconds(60))
    throw .closed
  }

  private func race(
    _ addresses: [String] = ["work.local", "100.101.102.103"],
    on clock: ManualClock,
    lost: @escaping @Sendable (String) -> Void = { _ in },
    dial: @escaping Dial
  ) -> Task<Result<String, LinkError>, Never> {
    // Unstructured: the race under test, which the test advances the clock under, cancels, or waits for.
    Task {
      await Result { () async throws(LinkError) in
        try await LinkDialer.race(
          addresses,
          within: .seconds(5),
          pause: { try await clock.sleep(for: $0) },
          dial: dial,
          lost: lost
        )
      }
    }
  }

  @Test("the asked address is tried alone for the head start")
  func headStart() async {
    let clock = ManualClock()
    let dialled = Told<String>()
    let racing = race(on: clock) { address, limit async throws(LinkError) in
      dialled.record(address)
      return try await Self.hanging(address, limit)
    }
    await dialled.until { dialled.all == ["work.local"] }
    await clock.until(asleep: .milliseconds(250))
    clock.advance(by: .milliseconds(249))
    #expect(clock.sleeping == 1)
    #expect(dialled.all == ["work.local"])
    clock.advance(by: .milliseconds(1))
    await dialled.until { dialled.all == ["work.local", "100.101.102.103"] }
    racing.cancel()
    _ = await racing.value
  }

  @Test("a later address that connects first wins")
  func laterWins() async throws {
    let clock = ManualClock()
    let racing = race(on: clock) { address, limit async throws(LinkError) in
      guard address == "work.local" else {
        return address
      }
      return try await Self.hanging(address, limit)
    }
    await clock.until(asleep: .milliseconds(250))
    clock.advance(by: .milliseconds(250))
    #expect(try await racing.value.get() == "100.101.102.103")
  }

  @Test("a link that finishes after the win is closed")
  func lateLinkClosed() async throws {
    let clock = ManualClock()
    let lost = Recorder<String>()
    let racing = race(
      on: clock,
      lost: { lost.record($0) },
      dial: { address, _ async throws(LinkError) in
        if address == "work.local" {
          // Finishes its handshake however it is told to stop, as a dial cancelled too late does.
          try? await ManualClock.never(.seconds(60))
        }
        return address
      }
    )
    await clock.until(asleep: .milliseconds(250))
    clock.advance(by: .milliseconds(250))
    #expect(try await racing.value.get() == "100.101.102.103")
    #expect(lost.all == ["work.local"])
  }

  @Test("another key ends the dial only when no address connects")
  func otherKey() async throws {
    let clock = ManualClock()
    let connects = race(on: clock) { address, _ async throws(LinkError) in
      guard address == "work.local" else {
        return address
      }
      throw .otherKey("work")
    }
    await clock.until(asleep: .milliseconds(250), .seconds(1))
    clock.advance(by: .milliseconds(250))
    #expect(try await connects.value.get() == "100.101.102.103")
    let fails = race(on: clock) { address, _ async throws(LinkError) in
      throw address == "work.local" ? LinkError.unreachable("work") : LinkError.otherKey("work")
    }
    await clock.until(asleep: .milliseconds(250))
    clock.advance(by: .milliseconds(250))
    let outcome = await fails.value
    #expect(throws: LinkError.otherKey("work")) { try outcome.get() }
  }

  @Test("Tailscale off ends the race only when nothing connects and no address has another key")
  func tailscaleOff() async throws {
    let clock = ManualClock()
    let fails = race(on: clock) { address, _ async throws(LinkError) in
      throw address == "work.local" ? LinkError.unreachable("work") : LinkError.tailscaleOff("work")
    }
    await clock.until(asleep: .milliseconds(250))
    clock.advance(by: .milliseconds(250))
    let failed = await fails.value
    #expect(throws: LinkError.tailscaleOff("work")) { try failed.get() }
    let connects = race(on: clock) { address, _ async throws(LinkError) in
      guard address == "work.local" else {
        throw .tailscaleOff("work")
      }
      try? await clock.sleep(for: .seconds(1))
      return address
    }
    await clock.until(asleep: .milliseconds(250), .seconds(1))
    clock.advance(by: .milliseconds(250))
    await clock.until(asleep: .seconds(1))
    clock.advance(by: .milliseconds(750))
    #expect(try await connects.value.get() == "work.local")
    let otherKey = race(on: clock) { address, _ async throws(LinkError) in
      throw address == "work.local" ? LinkError.otherKey("work") : LinkError.tailscaleOff("work")
    }
    await clock.until(asleep: .milliseconds(250), .seconds(1))
    clock.advance(by: .milliseconds(250))
    let keyed = await otherKey.value
    #expect(throws: LinkError.otherKey("work")) { try keyed.get() }
  }

  @Test("once an address answers with another key, the others are given a second more, not the whole limit")
  func afterOtherKey() async {
    let clock = ManualClock()
    let racing = race(on: clock) { address, limit async throws(LinkError) in
      guard address == "work.local" else {
        try? await clock.sleep(for: limit)
        throw .unreachable(address)
      }
      throw .otherKey("work")
    }
    await clock.until(asleep: .milliseconds(250), .seconds(1))
    clock.advance(by: .milliseconds(250))
    await clock.until(asleep: .seconds(1), .milliseconds(4_750))
    clock.advance(by: .milliseconds(750))
    let outcome = await racing.value
    #expect(throws: LinkError.otherKey("work")) { try outcome.get() }
  }

  @Test("the race stops at the dial's limit")
  func limit() async {
    let clock = ManualClock()
    let limits = Recorder<Duration>()
    let racing = race(on: clock) { address, limit async throws(LinkError) in
      limits.record(limit)
      try? await clock.sleep(for: limit)
      throw .unreachable(address)
    }
    await clock.until(asleep: .seconds(5), .milliseconds(250))
    clock.advance(by: .milliseconds(250))
    await clock.until(asleep: .seconds(5), .milliseconds(4_750))
    #expect(limits.all == [.seconds(5), .milliseconds(4_750)])
    clock.advance(by: .milliseconds(4_750))
    let outcome = await racing.value
    #expect(throws: LinkError.unreachable("work.local")) { try outcome.get() }
  }

  @Test("cancelling the race cancels every dial")
  func cancelled() async {
    let clock = ManualClock()
    let started = Told<String>()
    let stopped = Recorder<String>()
    let racing = race(on: clock) { address, _ async throws(LinkError) in
      started.record(address)
      try? await ManualClock.never(.seconds(60))
      stopped.record(address)
      throw .closed
    }
    await clock.until(asleep: .milliseconds(250))
    clock.advance(by: .milliseconds(250))
    await started.until { started.all.count == 2 }
    racing.cancel()
    let outcome = await racing.value
    #expect(throws: LinkError.closed) { try outcome.get() }
    #expect(stopped.all.sorted() == ["100.101.102.103", "work.local"])
  }

  @Test("a race cancelled after an address answered with another key ends closed")
  func cancelledAfterOtherKey() async {
    let clock = ManualClock()
    let started = Told<String>()
    let racing = race(on: clock) { address, limit async throws(LinkError) in
      started.record(address)
      guard address == "work.local" else {
        return try await Self.hanging(address, limit)
      }
      throw .otherKey("work")
    }
    await clock.until(asleep: .milliseconds(250), .seconds(1))
    clock.advance(by: .milliseconds(250))
    await started.until { started.all.count == 2 }
    racing.cancel()
    let outcome = await racing.value
    #expect(throws: LinkError.closed) { try outcome.get() }
  }

  @Test("a link made after the race was cancelled is closed, and the race ends closed")
  func cancelledThenConnected() async {
    let lost = Recorder<String>()
    let started = Told<String>()
    let racing = race(
      ["work.local"],
      on: ManualClock(),
      lost: { lost.record($0) },
      dial: { address, _ async throws(LinkError) in
        started.record(address)
        // Finishes its handshake however it is told to stop, as a dial cancelled too late does.
        try? await ManualClock.never(.seconds(60))
        return address
      }
    )
    await started.until { started.all == ["work.local"] }
    racing.cancel()
    let outcome = await racing.value
    #expect(throws: LinkError.closed) { try outcome.get() }
    #expect(lost.all == ["work.local"])
  }
}
