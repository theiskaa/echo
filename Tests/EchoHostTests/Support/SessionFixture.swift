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

  /// A message as a viewer sends it now: stamped, so it arrives fresh whatever the clock reads. Left unstamped, one
  /// sent over a second after the test's first would be dropped as late.
  static func fresh(_ message: InputMessage) -> InputMessage {
    message.stamped(HostTime.now())
  }

  /// A key as a viewer sends it now.
  static func fresh(_ key: Key) -> InputMessage {
    fresh(.key(key))
  }

  /// A session on `host` for a Mac viewer that may control unless told, on fakes, with no sound unless given, which it
  /// may hear unless its grant says otherwise; its waits pass only as `clock` moves.
  static func run(
    _ host: Link,
    screen: FakeScreen = FakeScreen(),
    hands: FakeHands = FakeHands(),
    sounding: Sounding = .none,
    soundGrant: SoundGrant = SoundGrant(leave: true),
    unlockGrant: Grant = Grant(false),
    controlGrant: Grant = Grant(true),
    on clock: ManualClock = ManualClock(),
    ended: AsyncStream<Closing> = AsyncStream { _ in },
    device: ViewerKind = .mac
  ) async {
    try? await HostSession.run(
      host,
      capturing: screen.capturing,
      posting: hands.posting,
      sounding: sounding,
      soundGrant: soundGrant,
      unlockGrant: unlockGrant,
      controlGrant: controlGrant,
      pause: { try await clock.sleep(for: $0) },
      ended: ended,
      device: device
    )
  }

  /// Run one visit over an in-memory link, closing it before waiting for the shared Mac.
  static func visit(
    screen: FakeScreen = FakeScreen(),
    hands: FakeHands = FakeHands(),
    sounding: Sounding = .none,
    soundGrant: SoundGrant = SoundGrant(leave: true),
    controlGrant: Grant = Grant(true),
    on clock: ManualClock = ManualClock(),
    _ test: (Link) async throws -> Void
  ) async rethrows {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    async let session: Void = run(
      host,
      screen: screen,
      hands: hands,
      sounding: sounding,
      soundGrant: soundGrant,
      controlGrant: controlGrant,
      on: clock
    )
    try await test(viewer)
    close()
    await session
  }

  /// A session on `host` posting through `hands`, never run, for a test that calls its tasks one at a time: its
  /// pauses and drag waits pass as `clock` moves, or never; it waits for `after` before it posts, when given; and its
  /// fetches are kept in `fetches` and read from `files`; its viewer may control unless `controlGrant` says otherwise.
  static func made(
    _ host: Link,
    hands: FakeHands = FakeHands(),
    on clock: ManualClock? = nil,
    after: (@Sendable () async -> Void)? = nil,
    fetches: HeldTransfers<Offered> = HeldTransfers(pause: ManualClock.never),
    files: FileSource = .disk,
    controlGrant: Grant = Grant(true)
  ) -> HostSession {
    var pause = ManualClock.never
    if let clock {
      pause = { try await clock.sleep(for: $0) }
    }
    return HostSession(
      link: host,
      capturing: FakeScreen().capturing,
      posting: hands.posting,
      sounding: .none,
      waits: HostSession.Waits(
        pause: pause,
        pace: ManualClock.never,
        quiet: ManualClock.never,
        elapsed: { .zero },
        drag: pause
      ),
      ties: HostSession.Ties(
        ended: AsyncStream { _ in },
        after: after,
        retire: { _ in },
        told: { _ in },
        arrived: { _, _ in },
        sent: { _, _ in },
        routes: nil,
        tailnetMacs: nil,
        controlGrant: controlGrant,
        soundGrant: SoundGrant(leave: true)
      ),
      files: HostSession.Files(
        landing: .refusing,
        drops: HeldTransfers(pause: ManualClock.never, discard: { $0.discard() }),
        fetches: fetches,
        source: files
      )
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

  /// The first thing the viewer heard of the shared Mac, once `host` sends a goodbye to mark the end of what it said
  /// so far: the goodbye itself when it said nothing before.
  static func firstSaid(on viewer: Link, from host: Link) async throws -> ControlMessage {
    try await host.control.send(.notice(.ended))
    return try await viewer.control.receive()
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
