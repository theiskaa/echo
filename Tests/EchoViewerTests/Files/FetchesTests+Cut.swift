import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoViewer

// Fetches of what the other Mac offered, against a shared Mac played by hand on the other end of a link in memory.
extension FetchesTests {
  // A fetch of movie.mov that came by itself, cut by the link once 100,000 bytes of it came: it waits for the
  // connection, with no session serving. The walk and the offer it came as.
  private func cut(_ fetches: Fetches, _ reports: Told<FetchReport?>) async throws -> (FileWalk, FileOffer) {
    let offered = try Self.offered(["/d/movie.mov"])
    let walk = FileWalk([URL(filePath: "/d/movie.mov")], source: Self.tree.source)
    let offer = try #require(
      FileOffer(purpose: offered.purpose, items: offered.items, bytes: offered.bytes, name: offered.name)
    )
    let item = try #require(walk.items.first)
    let entry = item.entry
    let file = try #require(item.source.flatMap(Self.tree.source.open))
    let bytes = try #require(file.read(100_000))
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as this returns, however it returns, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: session)
    defer { close() }
    fetches.letGo(since: 0)
    fetches.offer(offered, from: session, writes: true)
    let stream = try #require(await streams.next())
    _ = try await stream.next()
    try await stream.send(.offer(offer))
    #expect(try await stream.next() == .accept)
    try await stream.send(.entry(entry))
    try await stream.send(.data(try #require(FileData(bytes.prefix(FileData.longest)))))
    try await stream.send(.data(try #require(FileData(bytes.dropFirst(FileData.longest)))))
    await reports.until {
      if case .getting(let taken, _) = reports.last??.stage { taken == 100_000 } else { false }
    }
    return (walk, offer)
  }

  @Test("a fetch the link cut waits for the connection, and goes on from where it stopped on the next session")
  func resumedNext() async throws {
    let fake = FakeBringing()
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    // The first session: the shared Mac sends part of the file, then the link drops.
    let (walk, offer) = try await cut(fetches, reports)
    guard case .paused(let taken, _) = reports.last??.stage else {
      Issue.record("not waiting for the connection: \(String(describing: reports.last))")
      return
    }
    #expect(taken == 100_000)
    // The next session: the viewer takes it up, and the shared Mac goes on from where it stood.
    let (next, nextHost, closeNext) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    var nextStreams = nextHost.fileStreams()
      .makeAsyncIterator()
    let nextSession = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(next, as: nextSession)
    defer { closeNext() }
    let resuming = try #require(await nextStreams.next())
    let resume = FileResume(offer: offer)
    #expect(try await resuming.next() == .resume(resume))
    let end = await FileSending.resume(
      walk,
      as: resume,
      on: resuming,
      source: Self.tree.source,
      pace: Self.wide,
      cancelling: { _ in },
      lingering: Self.never,
      progress: { _ in }
    )
    await resuming.end()
    #expect(end == .landed(FileLanding(outcome: .onClipboard, name: "movie.mov")))
    #expect(fake.tree.events.contains("reopen /in/movie.mov at 100000"))
  }

  @Test(
    "a fetch taken up whose stream fails a moment before its connection ends is kept again, for the session after"
  )
  func resumedCutAgain() async throws {
    let fake = FakeBringing()
    let reports = Told<FetchReport?>()
    let clock = ManualClock()
    let waitsForEnd = Told<Void>()
    let pause: @Sendable (Duration) async throws -> Void = { duration in
      if duration == Transfers.linkEnding {
        waitsForEnd.record(())
      }
      try await clock.sleep(for: duration)
    }
    let fetches = Fetches(bringing: fake.bringing, pause: pause, elapsed: { .zero }, report: reports.record)
    let (_, offer) = try await cut(fetches, reports)
    let resume = FileResume(offer: offer)
    // The second session: the shared Mac's stream fails before the connection is seen to end.
    let (second, secondHost, closeSecond) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    var secondStreams = secondHost.fileStreams()
      .makeAsyncIterator()
    do {
      // Cancelled and waited for as this block ends, however it ends, once the link is closed.
      async let _: Void = fetches.serve(second, as: fetches.begin())
      defer { closeSecond() }
      let failing = try #require(await secondStreams.next())
      #expect(try await failing.next() == .resume(resume))
      await failing.end()
      await waitsForEnd.until { !waitsForEnd.all.isEmpty }
    }
    guard case .paused(let taken, _) = reports.last??.stage else {
      Issue.record("not waiting for the connection: \(String(describing: reports.last))")
      return
    }
    #expect(taken == 100_000)
    // The third session takes it up again.
    let (third, thirdHost, closeThird) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    var thirdStreams = thirdHost.fileStreams()
      .makeAsyncIterator()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(third, as: fetches.begin())
    defer { closeThird() }
    let resuming = try #require(await thirdStreams.next())
    #expect(try await resuming.next() == .resume(resume))
    await resuming.end()
  }

  @Test("a fetch waiting for the connection that the person cancels ends so, and what came of it is thrown away")
  func cancelledWaiting() async throws {
    let fake = FakeBringing()
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    _ = try await cut(fetches, reports)
    fetches.cancel()
    #expect(Self.ended(reports) == .failed(.cancelled))
    #expect(fake.tree.events.last == "discard /in")
    // Nothing is left to cancel or to end with the visit.
    let told = reports.all.count
    fetches.cancel()
    fetches.close()
    #expect(reports.all.count == told)
  }

  @Test("a fetch waiting for the connection as the visit ends is dropped, and what came of it is thrown away")
  func closedWaiting() async throws {
    let fake = FakeBringing()
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    _ = try await cut(fetches, reports)
    fetches.close()
    #expect(Self.ended(reports) == .dropped)
    #expect(fake.tree.events.last == "discard /in")
  }

  @Test("nothing is waited for with no fetch under way, nor for one kept while no session serves")
  func settledAtOnce() async throws {
    let fake = FakeBringing()
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    await fetches.settled()
    _ = try await cut(fetches, reports)
    await fetches.settled()
    fetches.close()
  }
}
