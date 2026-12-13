import EchoLink
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost

@Suite(.timeLimit(.minutes(1)))
struct HostSessionRepeatTests {
  private let keys = SessionFixture.keys

  @Test(
    "how a held key repeats here goes once the viewer asks, and a change goes at the first key down after all were up"
  )
  func paceSent() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands(readsRepeat: true)
    async let session: Void = SessionFixture.run(host, hands: hands)
    try await viewer.control.send(.keyRepeatWanted(KeyRepeatWanted()))
    #expect(try await pace(on: viewer) == .standard)
    let quick = try #require(KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000))
    hands.repeating.withLock { $0.now = quick }
    try await viewer.input.send(SessionFixture.fresh(try key(1, down: true)))
    #expect(try await pace(on: viewer) == quick)
    // Read again only once every key is up: not for a second key while the first is held.
    hands.repeating.withLock { $0.now = .off }
    try await viewer.input.send(SessionFixture.fresh(try key(2, down: true)))
    await eventually { hands.posted.withLock { $0.count } == 2 }
    #expect(hands.repeating.withLock { $0.reads } == 2)
    for message in [try key(1, down: false), try key(2, down: false), try key(3, down: true)] {
      try await viewer.input.send(SessionFixture.fresh(message))
    }
    #expect(try await pace(on: viewer) == .off)
    #expect(hands.repeating.withLock { $0.reads } == 3)
    close()
    _ = await session
  }

  @Test("a viewer let to watch only is never told how keys repeat here, and nothing is read for it, though it presses")
  func watchOnly() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands(readsRepeat: true)
    async let session: Void = SessionFixture.run(host, hands: hands, mayControl: false)
    try await viewer.control.send(.keyRepeatWanted(KeyRepeatWanted()))
    let notice = try await SessionFixture.next(on: viewer) { message -> Notice? in
      if case .keyRepeatPace = message {
        Issue.record("a watching viewer was told the pace")
      }
      guard case .notice(let notice) = message else {
        return nil
      }
      return notice
    }
    #expect(notice == .watchOnly)
    for message in [try key(1, down: true), try key(1, down: false), try key(2, down: true)] {
      try await viewer.input.send(SessionFixture.fresh(message))
    }
    #expect(try await SessionFixture.answered(probe: 7, on: viewer))
    close()
    _ = await session
    #expect(hands.repeating.withLock { $0.reads } == 0)
    #expect(hands.posted.withLock { $0 }.isEmpty)
  }

  @Test(
    "a read that finds the pace unchanged tells the viewer nothing, and the next change still goes",
    .timeLimit(.minutes(1))
  )
  func unchangedSaysNothing() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands(readsRepeat: true)
    async let session: Void = SessionFixture.run(host, hands: hands)
    try await viewer.control.send(.keyRepeatWanted(KeyRepeatWanted()))
    #expect(try await pace(on: viewer) == .standard)
    for message in [try key(1, down: true), try key(1, down: false)] {
      try await viewer.input.send(SessionFixture.fresh(message))
    }
    await eventually { hands.repeating.withLock { $0.reads } == 2 }
    hands.repeating.withLock { $0.now = .off }
    try await viewer.input.send(SessionFixture.fresh(try key(2, down: true)))
    #expect(try await pace(on: viewer) == .off)
    #expect(hands.repeating.withLock { $0.reads } == 3)
    close()
    _ = await session
  }

  @Test("a session started with Accessibility on lets go as its first check finds it off", .timeLimit(.minutes(1)))
  func firstCheckOff() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    hands.answers.withLock { $0 = [true, false] }
    async let session: Void = SessionFixture.run(host, hands: hands)
    let notice = try await SessionFixture.next(on: viewer) { message -> Notice? in
      guard case .notice(let notice) = message else {
        return nil
      }
      return notice
    }
    #expect(notice == .accessibilityOff)
    #expect(hands.posted.withLock { $0 } == [.letGo(LetGo())])
    close()
    _ = await session
  }

  @Test(
    "a key held as Accessibility went off is forgotten, so after it comes back the next press reads the pace",
    .timeLimit(.minutes(1))
  )
  func accessibilityBackRereads() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands(readsRepeat: true)
    async let session: Void? = try? HostSession.run(
      host,
      capturing: FakeScreen().capturing,
      posting: hands.posting,
      mayControl: true,
      pause: { _ in await Task.yield() },
      ended: AsyncStream { _ in },
      told: { _ in }
    )
    try await viewer.control.send(.keyRepeatWanted(KeyRepeatWanted()))
    #expect(try await pace(on: viewer) == .standard)
    try await viewer.input.send(SessionFixture.fresh(try key(1, down: true)))
    await eventually { hands.repeating.withLock { $0.reads } == 2 }
    for allowed in [false, true] {
      hands.allowed.withLock { $0 = allowed }
      let notice = try await SessionFixture.next(on: viewer) { message -> Notice? in
        guard case .notice(let notice) = message else {
          return nil
        }
        return notice
      }
      #expect(notice == (allowed ? .controlBack : .accessibilityOff))
    }
    hands.repeating.withLock { $0.now = .off }
    try await viewer.input.send(SessionFixture.fresh(try key(2, down: true)))
    #expect(try await pace(on: viewer) == .off)
    close()
    _ = await session
  }

  @Test("turning Accessibility off here lets go of every key the viewer held, so a later press isn't a repeat")
  func letGoAsControlGoesOff() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    async let session: Void? = try? HostSession.run(
      host,
      capturing: FakeScreen().capturing,
      posting: hands.posting,
      mayControl: true,
      pause: { _ in await Task.yield() },
      ended: AsyncStream { _ in },
      told: { _ in }
    )
    let down = SessionFixture.fresh(try key(51, down: true))
    try await viewer.input.send(down)
    await eventually { hands.posted.withLock { $0 } == [down] }
    hands.allowed.withLock { $0 = false }
    let notice = try await SessionFixture.next(on: viewer) { message -> Notice? in
      guard case .notice(let notice) = message else {
        return nil
      }
      return notice
    }
    #expect(notice == .accessibilityOff)
    #expect(hands.posted.withLock { $0 } == [down, .letGo(LetGo())])
    close()
    _ = await session
  }

  @Test("Caps Lock on is not a key held, so the first press after it still reads the pace", .timeLimit(.minutes(1)))
  func capsLockNotHeld() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands(readsRepeat: true)
    async let session: Void = SessionFixture.run(host, hands: hands)
    try await viewer.control.send(.keyRepeatWanted(KeyRepeatWanted()))
    #expect(try await pace(on: viewer) == .standard)
    let capsLock = try #require(Key(code: 57, down: true, modifiers: .capsLock))
    for message in [capsLock, try key(1, down: true), try key(1, down: false)] {
      try await viewer.input.send(SessionFixture.fresh(message))
    }
    await eventually { hands.repeating.withLock { $0.reads } == 2 }
    hands.repeating.withLock { $0.now = .off }
    try await viewer.input.send(SessionFixture.fresh(try key(2, down: true)))
    #expect(try await pace(on: viewer) == .off)
    close()
    _ = await session
  }

  @Test(
    "the screen locking lets go of the keys held here, and a key sent while locked counts as none, so the first press after it unlocks reads the pace",
    .timeLimit(.minutes(1))
  )
  func lockForgetsHeld() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands(readsRepeat: true)
    async let session: Void = SessionFixture.run(host, hands: hands)
    try await viewer.control.send(.keyRepeatWanted(KeyRepeatWanted()))
    #expect(try await pace(on: viewer) == .standard)
    try await viewer.input.send(SessionFixture.fresh(try key(1, down: true)))
    await eventually { hands.repeating.withLock { $0.reads } == 2 }
    for locked in [true, false] {
      hands.lock(locked)
      let notice = try await SessionFixture.next(on: viewer) { message -> Notice? in
        guard case .notice(let notice) = message else {
          return nil
        }
        return notice
      }
      #expect(notice == (locked ? .locked : .unlocked))
      if locked {
        // Sent while locked, so never posted: it counts as nothing held.
        let posted = hands.posted.withLock { $0.count }
        try await viewer.input.send(SessionFixture.fresh(try key(3, down: true)))
        await eventually { hands.posted.withLock { $0.count } == posted + 1 }
      }
    }
    hands.repeating.withLock { $0.now = .off }
    try await viewer.input.send(SessionFixture.fresh(try key(2, down: true)))
    #expect(try await pace(on: viewer) == .off)
    close()
    _ = await session
  }

  @Test("a viewer that never asks, as one from before, is never told how keys repeat here, and nothing is read for it")
  func neverAskedNeverTold() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands(readsRepeat: true)
    async let session: Void = SessionFixture.run(host, hands: hands)
    for message in [try key(1, down: true), try key(1, down: false), try key(2, down: true)] {
      try await viewer.input.send(SessionFixture.fresh(message))
    }
    await eventually { hands.posted.withLock { $0.count } == 3 }
    // Everything the shared Mac said before it answers the probe.
    try await viewer.control.send(.clockProbe(ClockProbe(id: 7, sent: 42)))
    var heard: [ControlMessage] = []
    while true {
      let message = try await viewer.control.receive()
      if case .clockReply(let reply) = message, reply.id == 7 {
        break
      }
      heard.append(message)
    }
    close()
    _ = await session
    #expect(!heard.contains { if case .keyRepeatPace = $0 { true } else { false } })
    #expect(hands.repeating.withLock { $0.reads } == 0)
  }

  private func key(_ code: UInt16, down: Bool) throws -> Key {
    try #require(Key(code: code, down: down, modifiers: []))
  }

  // The next pace the shared Mac tells, skipping its other messages.
  private func pace(on viewer: Link) async throws -> KeyRepeatPace {
    try await SessionFixture.next(on: viewer) { message in
      guard case .keyRepeatPace(let pace) = message else {
        return nil
      }
      return pace
    }
  }
}
