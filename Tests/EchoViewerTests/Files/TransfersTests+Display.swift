import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Synchronization
import Testing

@testable import EchoViewer

extension TransfersTests {
  @Test("a drop whose turn comes once another display came on screen is never offered, and its copies are removed")
  func dropMovedOff() async throws {
    let reports = Told<TransferReport>()
    let finished = Recorder<String>()
    let shown = Mutex(true)
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    try await serving(transfers) { nextStream in
      transfers.add(FileDrop(files: [URL(filePath: "/d/a.txt")], x: 1, y: 2))
      let first = try #require(await nextStream())
      var second = FileDrop(files: [URL(filePath: "/d/b.txt")], x: 3, y: 4) { finished.record("b.txt") }
      second.placed = { shown.withLock { $0 } }
      transfers.add(second)
      shown.withLock { $0 = false }
      #expect(try await Self.land(first)?.name == "a.txt")
      await reports.until { Self.ended(reports).count == 2 }
      await eventually { finished.all == ["b.txt"] }
      #expect(Self.ended(reports)["b.txt"] == .displayChanged)
      #expect(finished.all == ["b.txt"])
      let offered = reports.all.contains { report in
        guard report.name == "b.txt", case .sending = report.stage else {
          return false
        }
        return true
      }
      #expect(!offered)
    }
  }

  @Test("a drop the other Mac no longer holds, sent again from the start once another display came on screen, never is")
  func sentAgainMovedOff() async throws {
    let reports = Told<TransferReport>()
    let shown = Mutex(true)
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { reports.record($0) })
    _ = try await cutFirst(transfers, placed: { shown.withLock { $0 } })
    shown.withLock { $0 = false }
    try await serving(transfers) { nextStream in
      let resuming = try #require(await nextStream())
      _ = try await resuming.next()
      try await resuming.send(.refuse(.gone))
      try await resuming.finish()
      await resuming.end()
      var offered: FileOffer?
      while offered == nil {
        offered = try await Self.land(try #require(await nextStream()))
      }
      #expect(offered?.name == "b.txt")
      #expect(Self.ended(reports)["a.txt"] == .displayChanged)
    }
  }

  @Test("a drop offered at a place holds another display back until the other Mac answers its offer, then lets it go")
  func offerHoldsTheDisplay() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let released = Told<Bool>()
    let transfers = Transfers(source: Self.tree().source, pause: { _ in }, report: { _ in })
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let serving = Task { await transfers.serve(viewer, answered: { released.record(true) }) }
    #expect(!transfers.holdsDisplay)
    transfers.add(FileDrop(files: [URL(filePath: "/d/a.txt")], x: 1, y: 2))
    let stream = try #require(await streams.next())
    guard case .offer = try await stream.next() else {
      Issue.record("the drop wasn't offered")
      return
    }
    #expect(transfers.holdsDisplay)
    #expect(released.all.isEmpty)
    try await stream.send(.refuse(.noRoom))
    await released.until { !released.all.isEmpty }
    #expect(!transfers.holdsDisplay)
    await stream.end()
    close()
    serving.cancel()
    await serving.value
  }
}
