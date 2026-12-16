import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoViewer

// A wait for what never comes is cancelled at the time limit, which fails the test that waited.
@Suite(.timeLimit(.minutes(1)))
struct TransfersTests {
  let keys = (
    viewer: KeyHash.sample("viewer"),
    host: KeyHash.sample("host")
  )

  static func tree() -> FileTree {
    FileTree([
      "/d": .folder, "/d/a.txt": .file(.noise(300_000), runs: false),
      "/d/b.txt": .file(Data("b".utf8), runs: false),
    ])
  }

  // A pause in which the sender's wait for the shared Mac to end its side never runs out, and every shorter one is
  // over at once: a wait given up at once would close the stream while the shared Mac's end here still reads it, as
  // the sender's last word or a cancel, and its reads would fail with the connection.
  static let graceHeld: @Sendable (Duration) async throws -> Void = { duration in
    if duration >= FileGrace.lingering {
      try await ManualClock.never(duration)
    }
  }

  // Takes one transfer on the shared Mac's end: accepts it, gives credit back as it reads, and says it was saved, or
  // what else became of it, once `before` returns.
  static func land(
    _ stream: SideStream<FileMessage>,
    credit: Bool = true,
    as outcome: FileOutcome = .saved,
    before: () async -> Void = {}
  ) async throws -> FileOffer? {
    guard case .offer(let offer) = try await stream.next() else {
      return nil
    }
    try await stream.send(.accept)
    var ledger = SideCredit()
    while let message = try await stream.next() {
      if case .done = message {
        await before()
        try await stream.send(.landed(FileLanding(outcome: outcome, name: offer.name)))
        break
      }
      _ = ledger.add(SideCredit.cost(of: message))
      if credit, let more = ledger.wrote(SideCredit.cost(of: message)) {
        try await stream.send(.credit(more))
      }
    }
    try await stream.finish()
    await stream.end()
    return offer
  }

  @Test("a second drop waits its turn, and the first says one more is after it")
  func secondWaits() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let serving = Task { await transfers.serve(viewer) }
    transfers.add(FileDrop(files: [URL(filePath: "/d/a.txt")], x: 1, y: 2))
    let first = try #require(await streams.next())
    transfers.add(FileDrop(files: [URL(filePath: "/d/b.txt")], x: 3, y: 4))
    #expect(try await Self.land(first)?.name == "a.txt")
    let second = try #require(await streams.next())
    #expect(try await Self.land(second)?.name == "b.txt")
    await reports.until { reports.all.filter { if case .ended = $0.stage { true } else { false } }.count == 2 }
    #expect(reports.all.contains { $0.name == "a.txt" && $0.waiting == 1 })
    close()
    serving.cancel()
    await serving.value
  }

  @Test("a drop lands at a pace that never waits with neither its own clock nor the quiet one moving")
  func paceApartFromQuiet() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let reports = Told<TransferReport>()
    let quiet = ManualClock()
    let paced = ManualClock()
    let transfers = Transfers(
      source: Self.tree().source,
      pause: { _ in },
      quiet: { try await quiet.sleep(for: $0) },
      elapsed: paced.elapsed(),
      report: { reports.record($0) }
    )
    var streams = host.fileStreams()
      .makeAsyncIterator()
    // Cancelled and waited for as the test ends, however it ends.
    async let _: Void = transfers.serve(viewer)
    transfers.add(FileDrop(files: [URL(filePath: "/d/a.txt")], x: 1, y: 2))
    let first = try #require(await streams.next())
    #expect(try await Self.land(first)?.name == "a.txt")
    let landed = TransferReport.Stage.ended(.landed(FileLanding(outcome: .saved, name: "a.txt")))
    await reports.until { reports.all.contains { $0.stage == landed } }
    close()
  }

  @Test("a file that can't be read once offered is named by what was dropped that holds it, not by the first")
  func unreadableNamed() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let tree = Self.tree()
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: tree.source, pause: Self.graceHeld, report: { reports.record($0) })
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let serving = Task { await transfers.serve(viewer) }
    transfers.add(FileDrop(files: [URL(filePath: "/d/a.txt"), URL(filePath: "/d/b.txt")], x: 1, y: 2))
    let stream = try #require(await streams.next())
    // Emptied after it was offered, so its byte can't be read.
    tree.put(.file(Data(), runs: false), at: "/d/b.txt")
    _ = try await Self.land(stream)
    await reports.until { reports.all.contains { $0.stage == .ended(.failed(.couldntRead)) } }
    #expect(reports.all.last { $0.stage == .ended(.failed(.couldntRead)) }?.name == "b.txt")
    close()
    serving.cancel()
    await serving.value
  }

  @Test("a drop missing items an app never handed over says so as it ends")
  func missedReported() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let serving = Task { await transfers.serve(viewer) }
    transfers.add(FileDrop(files: [URL(filePath: "/d/a.txt")], x: 1, y: 2, missed: 2))
    _ = try await Self.land(try #require(await streams.next()))
    await reports.until { reports.all.contains { if case .ended = $0.stage { $0.missed == 2 } else { false } } }
    close()
    serving.cancel()
    await serving.value
  }

  @Test("progress is the bytes handed to the link over the bytes offered, reported a whole percent at a time")
  func progress() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let serving = Task { await transfers.serve(viewer) }
    transfers.add(FileDrop(files: [URL(filePath: "/d/a.txt")], x: 1, y: 2))
    _ = try await Self.land(try #require(await streams.next()))
    await reports.until { if case .ended = reports.last?.stage { true } else { false } }
    let sent = reports.all.compactMap { report -> UInt64? in
      guard case .sending(let sent, let total) = report.stage, total == 300_000 else {
        return nil
      }
      return sent
    }
    #expect(sent.first == 0)
    #expect(sent.last == 300_000)
    #expect(sent == sent.sorted())
    #expect(reports.last?.stage == .ended(.landed(FileLanding(outcome: .saved, name: "a.txt"))))
    close()
    serving.cancel()
    await serving.value
  }

  @Test("cancelling tells the other Mac and ends the transfer; the next drop still goes")
  func cancelling() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: Self.graceHeld, report: { reports.record($0) })
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let serving = Task { await transfers.serve(viewer) }
    transfers.add(FileDrop(files: [URL(filePath: "/d/a.txt")], x: 1, y: 2))
    transfers.add(FileDrop(files: [URL(filePath: "/d/b.txt")], x: 1, y: 2))
    let first = try #require(await streams.next())
    _ = try await first.next()
    try await first.send(.accept)
    // No credit comes back: the sender waits at the edge of what its pace lets sit unread, as behind a stalled Mac.
    // With no probe heard the pace stays where it starts, and once less than a piece is left below the edge, the
    // sender has sent all it may.
    let pace = SidePace()
    var read = 0
    while read <= pace.unread - (Framing.headerSize + pace.piece) {
      if let message = try await first.next() {
        read += SideCredit.cost(of: message)
      }
    }
    transfers.cancel()
    var last: FileMessage?
    while let message = try await first.next() {
      last = message
    }
    #expect(last == .failed(.cancelled))
    await first.end()
    await reports.until { reports.all.contains { $0.stage == .ended(.failed(.cancelled)) } }
    #expect(try await Self.land(try #require(await streams.next()))?.name == "b.txt")
    close()
    serving.cancel()
    await serving.value
  }

  @Test("a cancel while the offer waits for its answer ends the transfer at once, whether or not an answer comes")
  func cancelledBeforeAnswer() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let reports = Told<TransferReport>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let serving = Task { await transfers.serve(viewer) }
    transfers.add(FileDrop(files: [URL(filePath: "/d/a.txt")], x: 1, y: 2))
    let first = try #require(await streams.next())
    guard case .offer = try await first.next() else {
      Issue.record("no offer came")
      return
    }
    transfers.cancel()
    await reports.until { reports.all.contains { $0.stage == .ended(.failed(.cancelled)) } }
    await first.end()
    close()
    serving.cancel()
    await serving.value
    #expect(Self.ended(reports) == ["a.txt": .failed(.cancelled)])
  }

  // How each transfer that ended ended, by its name.
  static func ended(_ reports: Told<TransferReport>) -> [String: FileEnd] {
    var ended: [String: FileEnd] = [:]
    for report in reports.all {
      if case .ended(let end) = report.stage {
        ended[report.name] = end
      }
    }
    return ended
  }

  @Test("a drop made once the visit is over fails at once, and its copies are removed")
  func droppedAfterClose() async throws {
    let reports = Told<TransferReport>()
    let finished = Recorder<String>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    transfers.close()
    transfers.add(FileDrop(files: [URL(filePath: "/d/b.txt")], x: 1, y: 2) { finished.record("b.txt") })
    #expect(Self.ended(reports) == ["b.txt": .dropped])
    #expect(finished.all == ["b.txt"])
  }

  // Waits between pieces at once, and for a paste's patience on `clock`, which the test moves.
  static func pause(on clock: ManualClock) -> @Sendable (Duration) async throws -> Void {
    { duration in
      if duration == PasteHold.patience {
        try await clock.sleep(for: duration)
      }
    }
  }

  @Test("a drop landed whose other Mac never ends its side is let go exactly ten seconds later, not a moment sooner")
  func graceAfterLanding() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let reports = Told<TransferReport>()
    let clock = ManualClock()
    let transfers = Transfers(
      source: Self.tree().source,
      pause: { try await clock.sleep(for: $0) },
      quiet: ManualClock.never,
      elapsed: clock.elapsed(),
      report: { reports.record($0) }
    )
    var streams = host.fileStreams()
      .makeAsyncIterator()
    // Cancelled and waited for as the test ends, however it ends.
    async let _: Void = transfers.serve(viewer)
    transfers.add(FileDrop(files: [URL(filePath: "/d/b.txt")], x: 1, y: 2))
    let stream = try #require(await streams.next())
    guard case .offer = try await stream.next() else {
      Issue.record("no offer came")
      return
    }
    try await stream.send(.accept)
    // Every read gives a message until done: a stream that ended before it fails the test at once.
    while try #require(await stream.next()) != .done {}
    let landing = FileLanding(outcome: .saved, name: "b.txt")
    try await stream.send(.landed(landing))
    // The shared Mac answers but never ends its side.
    await clock.until(asleep: .seconds(10))
    clock.advance(by: .seconds(10) - .nanoseconds(1))
    #expect(clock.sleeping == 1)
    #expect(!reports.all.contains { $0.stage == .ended(.landed(landing)) })
    clock.advance(by: .nanoseconds(1))
    await reports.until { reports.all.contains { $0.stage == .ended(.landed(landing)) } }
    await stream.end()
    close()
  }
}
