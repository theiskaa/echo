import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoHost

// Files from the viewer against the gate's phases: what a session handed over, or still waiting on the one before,
// takes, refuses or leaves held.
extension ArrivalsTests {
  // Sends `files` as `purpose` to arrivals behind `gate`, which a session's door hands the stream to once its offer is
  // read; `during` runs once while they arrive. A drop goes to the point the fake hands show.
  func arrived(
    _ files: [String],
    as purpose: FilePurpose,
    hands: FakeHands,
    landing: FakeLanding,
    gate: InputGate,
    keeper: HeldTransfers<HeldDrop> = HeldTransfers(pause: ManualClock.never, discard: { $0.discard() }),
    during: @escaping @Sendable () -> Void = {}
  ) async throws -> FileEnd {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let arrivals = Arrivals(
      viewer: keys.viewer,
      keeper: keeper,
      landing: landing.landing,
      posting: hands.posting,
      gate: gate,
      arrived: { _, _ in },
      elapsed: { .zero }
    )
    let (arriving, arrive) = AsyncStream<(SideStream<FileMessage>, Arrivals.Opening)>.makeStream()
    let streams = host.fileStreams()
    async let taken: Void = arrivals.take(arriving)
    let source = Self.tree().source
    let walk = FileWalk(files.map { URL(filePath: $0) }, source: source)
    let dropped = purpose == .dropped
    let offer = try #require(
      FileOffer(
        purpose: purpose,
        x: dropped ? 10 : 0,
        y: dropped ? 20 : 0,
        items: UInt32(walk.items.count),
        bytes: walk.bytes,
        name: walk.roots[0]
      )
    )
    let stream = try await viewer.openFileStream()
    async let sorted: Void = {
      for await arrived in streams {
        if case .offer(let offer) = try? await arrived.next() {
          arrive.yield((arrived, .offer(offer)))
        }
        arrive.finish()
        return
      }
    }()
    let end = await FileSending.send(
      walk,
      as: offer,
      on: stream,
      source: source,
      pace: Self.pace(once: { _ in during() }, viewer),
      cancelling: { _ in },
      lingering: Self.never,
      progress: { _ in }
    )
    await stream.end()
    close()
    _ = await sorted
    _ = await taken
    return end
  }

  @Test("a resume waiting for a drop still being placed gives way at once to the next transfer, and says nothing")
  func waitingResumeGivesWay() async throws {
    let clock = ManualClock()
    let keeper = HeldTransfers<HeldDrop>(pause: { try await clock.sleep(for: $0) }, discard: { $0.discard() })
    // Still being placed on a session before, so a resume waits for it.
    _ = await keeper.begin(keys.viewer)
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    defer { close() }
    let arrivals = Arrivals(
      viewer: keys.viewer,
      keeper: keeper,
      landing: FakeLanding().landing,
      posting: FakeHands().posting,
      gate: InputGate(true),
      arrived: { _, _ in },
      elapsed: { .zero }
    )
    let (arriving, arrive) = AsyncStream<(SideStream<FileMessage>, Arrivals.Opening)>.makeStream()
    var streams = host.fileStreams()
      .makeAsyncIterator()
    async let taken: Void = arrivals.take(arriving)
    let offer = try #require(FileOffer(purpose: .dropped, x: 10, y: 20, items: 1, bytes: 4, name: "a"))
    let first = try await viewer.openFileStream()
    try await first.send(.resume(FileResume(offer: offer)))
    let resumed = try #require(await streams.next())
    _ = try? await resumed.next()
    arrive.yield((resumed, .resume(FileResume(offer: offer))))
    await eventually { clock.sleeping == 1 }
    // The viewer gave that resume up and took the drop up again on a new stream, as after a cancel.
    let second = try await viewer.openFileStream()
    try await second.send(.resume(FileResume(offer: offer)))
    let again = try #require(await streams.next())
    _ = try? await again.next()
    arrive.yield((again, .resume(FileResume(offer: offer))))
    #expect(try await first.next() == nil)
    arrive.finish()
    _ = await taken
    #expect(try await second.next() == nil)
    await first.end()
    await second.end()
  }

  // A keeper holding a drop that failed, for the viewer to take up.
  private func holding() async throws -> (keeper: HeldTransfers<HeldDrop>, offer: FileOffer) {
    let keeper = HeldTransfers<HeldDrop>(pause: ManualClock.never, discard: { $0.discard() })
    let offer = try #require(FileOffer(purpose: .dropped, x: 1, y: 1, items: 1, bytes: 1, name: "held"))
    let ticket = await keeper.begin(keys.viewer)
    await keeper.end(ticket, keeping: (.failed(.cancelled), offer))
    return (keeper, offer)
  }

  @Test("a drop offered afresh while the session before still lets go is taken, and posted once it has let go")
  func dropWhileWaiting() async throws {
    let hands = FakeHands()
    hands.takesDrops.withLock { $0 = true }
    let landing = FakeLanding()
    let gate = InputGate(true, waiting: true)
    async let arriving = arrived(["/d/report.pdf"], as: .dropped, hands: hands, landing: landing, gate: gate)
    // Let go only once the drop waits to be placed: one placed without waiting finds the session before holding on.
    await eventually { gate.release.isWaitedOn }
    #expect(hands.drops.withLock { $0.isEmpty })
    gate.open()
    let end = try await arriving
    #expect(end == .landed(FileLanding(outcome: .dropped, name: "report.pdf")))
    #expect(hands.drops.withLock { $0.count } == 1)
  }

  @Test("a drop offered once the session is handed over is refused, and what is held for the viewer stays held")
  func dropWhenClosed() async throws {
    let (keeper, offer) = try await holding()
    let gate = InputGate(true)
    gate.close()
    let hands = FakeHands()
    let end = try await arrived(
      ["/d/report.pdf"],
      as: .dropped,
      hands: hands,
      landing: FakeLanding(),
      gate: gate,
      keeper: keeper
    )
    #expect(end == .refused(.notAllowed))
    #expect(await keeper.take(keys.viewer, offer: offer).taken != nil)
  }

  @Test("a resume on a session handed over isn't taken up: the drop the link cut stays held for the next session")
  func resumeWhenClosed() async throws {
    let keeper = HeldTransfers<HeldDrop>(pause: ManualClock.never, discard: { $0.discard() })
    let landing = FakeLanding()
    #expect(try await session(drops: keeper, landing: landing) { try await Self.cutDrop($0, $1) } == .cut)
    let offer = try Self.bigDrop().offer
    let gate = InputGate(true)
    gate.close()
    try await resumed(offer, keeper: keeper, landing: landing, gate: gate)
    #expect(await keeper.take(keys.viewer, offer: offer).taken != nil)
    #expect(landing.tree.node("/held/big") != nil)
  }

  @Test(
    "a resume whose session is handed over as the keeper gives it the drop puts the drop back untouched, for the next"
  )
  func closedWhileTaking() async throws {
    let (waits, wait) = AsyncStream<Void>.makeStream()
    let keeper = HeldTransfers<HeldDrop>(
      pause: { duration in
        if duration == HeldTransfers<HeldDrop>.settling {
          wait.yield()
        }
        try await ManualClock.never(duration)
      },
      discard: { $0.discard() }
    )
    let landing = FakeLanding()
    #expect(try await session(drops: keeper, landing: landing) { try await Self.cutDrop($0, $1) } == .cut)
    let offer = try Self.bigDrop().offer
    // Under way again, as on a session before that hasn't handed it over yet, so the resume waits for it.
    let (held, ticket) = try #require(await keeper.take(keys.viewer, offer: offer).taken)
    let gate = InputGate(true)
    try await resumed(offer, keeper: keeper, landing: landing, gate: gate) {
      for await _ in waits {
        break
      }
      gate.close()
      await keeper.end(ticket, keeping: (held, offer))
    }
    #expect(await keeper.take(keys.viewer, offer: offer).taken != nil)
    #expect(landing.tree.node("/held/big") != nil)
  }

  // Resumes `offer` on arrivals behind `gate`, as a session's door hands the stream to them; `during` runs once it is
  // handed over, before the arrivals end.
  private func resumed(
    _ offer: FileOffer,
    keeper: HeldTransfers<HeldDrop>,
    landing: FakeLanding,
    gate: InputGate,
    during: @Sendable () async -> Void = {}
  ) async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let arrivals = Arrivals(
      viewer: keys.viewer,
      keeper: keeper,
      landing: landing.landing,
      posting: FakeHands().posting,
      gate: gate,
      arrived: { _, _ in },
      elapsed: { .zero }
    )
    let (arriving, arrive) = AsyncStream<(SideStream<FileMessage>, Arrivals.Opening)>.makeStream()
    let streams = host.fileStreams()
    async let taken: Void = arrivals.take(arriving)
    let stream = try await viewer.openFileStream()
    try await stream.send(.resume(FileResume(offer: offer)))
    for await arrived in streams {
      _ = try? await arrived.next()
      arrive.yield((arrived, .resume(FileResume(offer: offer))))
      break
    }
    await during()
    arrive.finish()
    _ = await taken
    await stream.end()
    close()
  }
}
