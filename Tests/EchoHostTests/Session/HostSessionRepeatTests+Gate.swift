import EchoLink
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoHost

// How a held key repeats here, against where the session stands as the viewer asks or a key goes down.
extension HostSessionRepeatTests {
  @Test("an ask for how keys repeat that comes as the session is handed over reads nothing and tells nothing")
  func askWhenClosed() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: SessionFixture.keys.viewer, host: SessionFixture.keys.host)
    let hands = FakeHands(readsRepeat: true)
    let read = try #require(hands.posting.keyRepeat)
    let wires = HostSession.Wires(gate: InputGate(true, waiting: true))
    wires.wantRepeat.yield()
    wires.gate.close()
    wires.checkRepeat.finish()
    try await SessionFixture.made(host, hands: hands)
      .keyRepeat(read, wires)
    #expect(hands.repeating.withLock { $0.reads } == 0)
    #expect(try await SessionFixture.firstSaid(on: viewer, from: host) == .notice(.ended))
    close()
  }

  @Test("a key down that asks for the pace again as the session is handed over reads nothing and tells nothing")
  func checkWhenClosed() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: SessionFixture.keys.viewer, host: SessionFixture.keys.host)
    let hands = FakeHands(readsRepeat: true)
    let read = try #require(hands.posting.keyRepeat)
    let session = SessionFixture.made(host, hands: hands)
    let wires = HostSession.Wires(gate: InputGate(true))
    wires.wantRepeat.yield()
    try await withThrowingTaskGroup(of: Void.self) { group in
      group.addTask { try await session.keyRepeat(read, wires) }
      _ = try await SessionFixture.next(on: viewer) { if case .keyRepeatPace(let pace) = $0 { pace } else { nil } }
      wires.gate.close()
      wires.checkRepeat.yield()
      wires.checkRepeat.finish()
      try await group.waitForAll()
    }
    #expect(hands.repeating.withLock { $0.reads } == 1)
    #expect(try await SessionFixture.firstSaid(on: viewer, from: host) == .notice(.ended))
    close()
  }

  @Test(
    "a pace read as the session is handed over is never told, though it changed, whether the first read or a later one",
    arguments: [1, 2]
  )
  func readAsClosed(held: Int) async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: SessionFixture.keys.viewer, host: SessionFixture.keys.host)
    let quick = try #require(KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000))
    let (reads, release) = (Told<Void>(), Release())
    // The read numbered `held` waits until the test lets it go, then finds a pace other than the one told before.
    let read: @Sendable () async -> KeyRepeatPace = {
      reads.record(())
      guard reads.all.count == held else {
        return .standard
      }
      await release.wait()
      return quick
    }
    let session = SessionFixture.made(host, hands: FakeHands())
    let wires = HostSession.Wires(gate: InputGate(true))
    wires.wantRepeat.yield()
    try await withThrowingTaskGroup(of: Void.self) { group in
      group.addTask { try await session.keyRepeat(read, wires) }
      if held > 1 {
        let first = try await SessionFixture.next(on: viewer) { message in
          if case .keyRepeatPace(let pace) = message { pace } else { nil }
        }
        #expect(first == .standard)
        wires.checkRepeat.yield()
      }
      await reads.until { reads.all.count == held }
      wires.gate.close()
      release.open()
      wires.checkRepeat.finish()
      try await group.waitForAll()
    }
    #expect(try await SessionFixture.firstSaid(on: viewer, from: host) == .notice(.ended))
    close()
  }
}
