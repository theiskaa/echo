import EchoLink
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost

@Suite(.timeLimit(.minutes(1)))
struct HostSessionUnlockTests {
  private let keys = SessionFixture.keys

  @Test("a viewer let unlock this Mac hears so after the lock's notice as its password may go, and not once leave goes")
  func toldAfterLock() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    let grant = UnlockGrant(true)
    hands.lock(false)
    async let session: Void = SessionFixture.run(host, hands: hands, unlockGrant: grant)
    #expect(try await SessionFixture.answered(probe: 1, on: viewer))
    hands.lock(true, atLockScreen: true)
    let heard = try await Self.untilMayUnlock(on: viewer)
    #expect(heard.locked)
    #expect(heard.allowed)
    #expect(hands.unlocking.withLock { $0.last } == true)
    grant.answer(false)
    #expect(try await !Self.untilMayUnlock(on: viewer).allowed)
    #expect(hands.unlocking.withLock { $0.last } == false)
    close()
    _ = await session
  }

  @Test("with another account in front, or without leave, the viewer hears only that the Mac is locked")
  func nothingWithoutLeaveOrAway() async throws {
    for (granted, atLockScreen) in [(true, false), (false, true)] {
      let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
      let hands = FakeHands()
      hands.lock(false)
      async let session: Void = SessionFixture.run(host, hands: hands, unlockGrant: UnlockGrant(granted))
      #expect(try await SessionFixture.answered(probe: 1, on: viewer))
      hands.lock(true, atLockScreen: atLockScreen)
      _ = try await SessionFixture.next(on: viewer) { $0 == .notice(.locked) ? true : nil }
      try await viewer.control.send(.clockProbe(ClockProbe(id: 2, sent: 42)))
      var heard: [ControlMessage] = []
      while true {
        let message = try await viewer.control.receive()
        if case .clockReply(let reply) = message, reply.id == 2 {
          break
        }
        heard.append(message)
      }
      #expect(!heard.contains { if case .mayUnlock = $0 { true } else { false } })
      close()
      _ = await session
    }
  }

  @Test("a closed lid shuts the lock screen to a viewer let unlock it, and the viewer hears why, then that it opened")
  func lidShutsTheDoor() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    hands.lock(false)
    async let session: Void = SessionFixture.run(host, hands: hands, unlockGrant: UnlockGrant(true))
    #expect(try await SessionFixture.answered(probe: 1, on: viewer))
    hands.lock(true, atLockScreen: true)
    #expect(try await Self.untilMayUnlock(on: viewer).allowed)
    hands.lid(true)
    #expect(try await !Self.untilMayUnlock(on: viewer).allowed)
    #expect(try await Self.untilLid(on: viewer))
    hands.lid(false)
    #expect(try await Self.untilMayUnlock(on: viewer).allowed)
    #expect(try await !Self.untilLid(on: viewer))
    close()
    _ = await session
  }

  // What the viewer was told next of the lid.
  private static func untilLid(on viewer: Link) async throws -> Bool {
    try await SessionFixture.next(on: viewer) { message in
      if case .lid(let lid) = message { lid.closed } else { nil }
    }
  }

  // Whether the lock's notice came first, and what the viewer was told next of unlocking.
  private static func untilMayUnlock(on viewer: Link) async throws -> (locked: Bool, allowed: Bool) {
    var locked = false
    while true {
      switch try await viewer.control.receive() {
      case .notice(.locked):
        locked = true
      case .mayUnlock(let may):
        return (locked, may.allowed)
      default:
        continue
      }
    }
  }
}
