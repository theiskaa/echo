import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoHost

extension ArrivalsTests {
  // One session on the shared Mac's end with `drops` held across sessions, posting only once `after` returns, run
  // while `body` plays the viewer, handed its end of the link and a call that cuts the link under both. Returns once
  // the session has ended.
  func session<Value: Sendable>(
    drops: HeldTransfers<HeldDrop>,
    landing: FakeLanding,
    after: (@Sendable () async -> Void)? = nil,
    _ body: @Sendable (Link, @escaping @Sendable () -> Void) async throws -> Value
  ) async throws -> Value {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let hands = FakeHands()
    hands.takesDrops.withLock { $0 = true }
    async let session: Void? = try? HostSession.run(
      host,
      capturing: FakeScreen().capturing,
      posting: hands.posting,
      mayControl: true,
      pause: ManualClock.never,
      ended: AsyncStream { _ in },
      told: { _ in },
      landing: landing.landing,
      drops: drops,
      after: after
    )
    try await viewer.control.send(.clockProbe(ClockProbe(id: 1, sent: 42)))
    while true {
      if case .clockReply = try await viewer.control.receive() {
        break
      }
    }
    let value = try await body(viewer, close)
    close()
    _ = await session
    return value
  }

  static let big = Data.noise(1_000_000)

  static let bigTree = FileTree(["/d": .folder, "/d/big": .file(big, runs: false)])

  static func bigDrop() throws -> (walk: FileWalk, offer: FileOffer) {
    let walk = FileWalk([URL(filePath: "/d/big")], source: bigTree.source)
    let offer = try #require(FileOffer(purpose: .dropped, x: 10, y: 20, items: 1, bytes: walk.bytes, name: "big"))
    return (walk, offer)
  }

  // A pace that waits after every piece and cuts the link at the tenth wait, once more than a credit window has gone
  // and before the big file has: its clock stands still, so no piece is ever behind and sent without a wait.
  static func cutting(_ close: @escaping @Sendable () -> Void) -> FileSending.Pace {
    let pieces = Mutex(0)
    return FileSending.Pace(
      piece: { FileData.longest },
      sent: { _ in 3_000_000 },
      wait: { _ in
        if pieces.withLock({ count in
          count += 1
          return count == 10
        }) {
          close()
        }
      },
      now: { .zero },
      quiet: ManualClock.never
    )
  }

  // Sends the big drop on a new stream, cutting the link part way, so the shared Mac has written some of it.
  static func cutDrop(_ viewer: Link, _ close: @escaping @Sendable () -> Void) async throws -> FileEnd {
    let (walk, offer) = try bigDrop()
    let stream = try await viewer.openFileStream()
    let end = await FileSending.send(
      walk,
      as: offer,
      on: stream,
      source: bigTree.source,
      pace: cutting(close),
      cancelling: { _ in },
      lingering: never,
      progress: { _ in }
    )
    await stream.end()
    return end
  }

  // Takes up the big drop on a new stream, as the viewer does on its next session.
  static func resumeDrop(_ viewer: Link) async throws -> FileEnd {
    let (walk, offer) = try bigDrop()
    let resume = FileResume(offer: offer)
    let stream = try await viewer.openFileStream()
    try await stream.send(.resume(resume))
    let end = await FileSending.resume(
      walk,
      as: resume,
      on: stream,
      source: bigTree.source,
      pace: pace,
      cancelling: { _ in },
      lingering: never,
      progress: { _ in }
    )
    await stream.end()
    return end
  }

  @Test("a drop the link cut lands once, whole, after the viewer takes it up on its next session")
  func cutThenResumed() async throws {
    let drops = HeldTransfers<HeldDrop>(pause: ManualClock.never, discard: { $0.discard() })
    let landing = FakeLanding()
    #expect(try await session(drops: drops, landing: landing) { try await Self.cutDrop($0, $1) } == .cut)
    #expect(landing.tree.node("/held/big") != nil)
    let resumed = try await session(drops: drops, landing: landing) { viewer, _ in try await Self.resumeDrop(viewer) }
    #expect(resumed == .landed(FileLanding(outcome: .dropped, name: "big")))
    #expect(landing.tree.node("/arriving/big") == .file(Self.big, runs: false))
    let reopened = landing.tree.events.first { $0.hasPrefix("reopen /arriving/big at ") }
    #expect(reopened != nil && reopened != "reopen /arriving/big at 0")
  }

  @Test(
    "a drop the link cut is taken up while the session before still lets go of what it held, and posted once it has"
  )
  func resumedWhileLettingGo() async throws {
    let drops = HeldTransfers<HeldDrop>(pause: ManualClock.never, discard: { $0.discard() })
    let landing = FakeLanding()
    #expect(try await session(drops: drops, landing: landing) { try await Self.cutDrop($0, $1) } == .cut)
    let before = Ending()
    defer { before.finish() }
    // The session before lets go once the drop arrived whole, as it is kept, before it is put anywhere.
    landing.keeping.withLock { $0 = { before.finish() } }
    let resuming: @Sendable (Link, @escaping @Sendable () -> Void) async throws -> FileEnd = { viewer, _ in
      try await Self.resumeDrop(viewer)
    }
    let resumed = try await session(drops: drops, landing: landing, after: { await before.wait() }, resuming)
    #expect(resumed == .landed(FileLanding(outcome: .dropped, name: "big")))
    #expect(landing.tree.node("/arriving/big") == .file(Self.big, runs: false))
  }

  @Test("a resume of a drop that had landed answers its landing, and nothing comes twice")
  func landedAnswered() async throws {
    let drops = HeldTransfers<HeldDrop>(pause: ManualClock.never, discard: { $0.discard() })
    let landing = FakeLanding()
    let first = try await session(drops: drops, landing: landing) { viewer, _ in
      let (walk, offer) = try Self.bigDrop()
      let stream = try await viewer.openFileStream()
      let end = await FileSending.send(
        walk,
        as: offer,
        on: stream,
        source: Self.bigTree.source,
        pace: Self.pace,
        cancelling: { _ in },
        lingering: Self.never,
        progress: { _ in }
      )
      await stream.end()
      return end
    }
    let again = try await session(drops: drops, landing: landing) { viewer, _ in try await Self.resumeDrop(viewer) }
    #expect(again == first)
    let made = landing.tree.events.filter { $0 == "file /arriving/big" }
    #expect(made.count == 1)
  }

  @Test("a resume of a drop that isn't held is refused as gone")
  func nothingHeld() async throws {
    let drops = HeldTransfers<HeldDrop>(pause: ManualClock.never, discard: { $0.discard() })
    let end = try await session(drops: drops, landing: FakeLanding()) { viewer, _ in try await Self.resumeDrop(viewer) }
    #expect(end == .refused(.gone))
  }

  @Test("a drop taken up that no longer fits is refused, and what was held of it is thrown away")
  func resumeRoom() async throws {
    let drops = HeldTransfers<HeldDrop>(pause: ManualClock.never, discard: { $0.discard() })
    let landing = FakeLanding()
    _ = try await session(drops: drops, landing: landing) { try await Self.cutDrop($0, $1) }
    landing.room.withLock { $0 = Int64(Room.spare) + 1 }
    let end = try await session(drops: drops, landing: landing) { viewer, _ in try await Self.resumeDrop(viewer) }
    #expect(end == .refused(.noRoom))
    #expect(landing.tree.events.last == "discard /held")
  }

  @Test("a drop whose held folder can't be taken back is refused as gone, as a resume can't say otherwise")
  func folderNotTaken() async throws {
    let drops = HeldTransfers<HeldDrop>(pause: ManualClock.never, discard: { $0.discard() })
    let landing = FakeLanding()
    _ = try await session(drops: drops, landing: landing) { try await Self.cutDrop($0, $1) }
    landing.tree.put(.folder, at: "/arriving")
    let end = try await session(drops: drops, landing: landing) { viewer, _ in try await Self.resumeDrop(viewer) }
    #expect(end == .refused(.gone))
  }

  @Test("a paste the link cut isn't held: taking it up finds nothing")
  func pasteNotHeld() async throws {
    let drops = HeldTransfers<HeldDrop>(pause: ManualClock.never, discard: { $0.discard() })
    let landing = FakeLanding()
    let paste = try #require(FileOffer(purpose: .pastedFiles, items: 1, bytes: UInt64(Self.big.count), name: "big"))
    _ = try await session(drops: drops, landing: landing) { viewer, close in
      let walk = FileWalk([URL(filePath: "/d/big")], source: Self.bigTree.source)
      let stream = try await viewer.openFileStream()
      let end = await FileSending.send(
        walk,
        as: paste,
        on: stream,
        source: Self.bigTree.source,
        pace: Self.cutting(close),
        cancelling: { _ in },
        lingering: Self.never,
        progress: { _ in }
      )
      await stream.end()
      return end
    }
    let held = await drops.take(keys.viewer, offer: paste).taken
    #expect(held == nil)
  }
}
