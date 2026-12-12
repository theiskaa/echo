import EchoLink
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost

struct HostSessionRepeatTests {
  private let keys = SessionFixture.keys

  @Test(
    "how a held key repeats here goes as the session starts, and a change goes at the first key down after all were up"
  )
  func paceSent() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands(readsRepeat: true)
    async let session: Void = SessionFixture.run(host, hands: hands)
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

  @Test("a viewer let to watch only is never told how keys repeat here, and nothing is read for it")
  func watchOnly() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands(readsRepeat: true)
    async let session: Void = SessionFixture.run(host, hands: hands, mayControl: false)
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
    #expect(hands.repeating.withLock { $0.reads } == 0)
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
