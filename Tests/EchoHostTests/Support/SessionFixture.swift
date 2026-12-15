import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

/// What the tests of a session share: the two Macs' keys, a session on fakes, and what a viewer reads of it.
enum SessionFixture {
  static let keys = (
    viewer: KeyHash.sample("viewer"),
    host: KeyHash.sample("host")
  )

  /// A key as a viewer sends it now: stamped, so it arrives fresh whatever the clock reads.
  static func fresh(_ key: Key) -> InputMessage {
    let message = InputMessage.key(key)
    return message.stamped(HostTime.now())
  }

  /// A session on `host` for a viewer that may control unless told, on fakes, with no sound unless given, which it may
  /// hear unless its grant says otherwise; its waits pass only as `clock` moves.
  static func run(
    _ host: Link,
    screen: FakeScreen = FakeScreen(),
    hands: FakeHands = FakeHands(),
    sounding: Sounding = .none,
    soundGrant: SoundGrant = SoundGrant(leave: true),
    mayControl: Bool = true,
    on clock: ManualClock = ManualClock(),
    ended: AsyncStream<Closing> = AsyncStream { _ in }
  ) async {
    try? await HostSession.run(
      host,
      capturing: screen.capturing,
      posting: hands.posting,
      sounding: sounding,
      soundGrant: soundGrant,
      mayControl: mayControl,
      pause: { try await clock.sleep(for: $0) },
      ended: ended,
      told: { _ in }
    )
  }

  /// The first control message from the shared Mac that `match` takes, skipping others.
  static func next<Value>(on viewer: Link, _ match: (ControlMessage) -> Value?) async throws -> Value {
    while true {
      if let value = match(try await viewer.control.receive()) {
        return value
      }
    }
  }

  /// Whether a clock probe sent now is answered, which only a running session does.
  static func answered(probe id: UInt32, on viewer: Link) async throws -> Bool {
    try await viewer.control.send(.clockProbe(ClockProbe(id: id, sent: 42)))
    while true {
      if case .clockReply(let reply) = try await viewer.control.receive(), reply.id == id {
        return true
      }
    }
  }

  /// The number of displays in the next listing the viewer gets.
  static func listing(on viewer: Link) async throws -> Int {
    while true {
      if case .displays(let displays) = try await viewer.control.receive() {
        return displays.list.count
      }
    }
  }
}
