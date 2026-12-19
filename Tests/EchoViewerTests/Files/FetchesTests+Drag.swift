import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoViewer

// Fetches of what the other Mac offered, against a shared Mac played by hand on the other end of a link in memory.
extension FetchesTests {
  // The shared Mac's side of a drag's fetch: reads it, then sends `urls` as a drag, named as the offer's first item.
  private static func send(drag: DragOffered, _ urls: [URL], on stream: SideStream<FileMessage>) async throws -> FileEnd
  {
    guard case .fetch(let fetch) = try await stream.next(), fetch.id == drag.id else {
      return .dropped
    }
    let walk = FileWalk(urls, source: tree.source)
    let name = drag.items.first?.name ?? ""
    let offer = try #require(
      FileOffer(purpose: .dragged, items: UInt32(walk.items.count), bytes: walk.bytes, name: name)
    )
    let end = await FileSending.send(
      walk,
      as: offer,
      on: stream,
      source: tree.source,
      pace: wide,
      cancelling: { _ in },
      lingering: never,
      progress: { _ in }
    )
    await stream.end()
    return end
  }

  @Test("a drag is fetched once a place takes it, handed whole to where it was dropped, and told saved there")
  func dragPlaced() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing()
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: session)
    defer { close() }
    let item = try #require(DragItem(.file, named: "report.pdf"))
    let drag = try #require(DragOffered(id: 2, items: [item]))
    let delivered = Recorder<[URL]>()
    let placement = try #require(DragPlacement(folder: "Projects", first: "report.pdf", placed: 1, asked: 1))
    let delivery = DragDelivery(
      deliver: { urls in
        delivered.record(urls)
        return placement
      },
      failed: { Issue.record("a placed drag's promises failed") }
    )
    fetches.fetch(drag: drag, from: session, delivery: delivery)
    let urls = [URL(filePath: "/d/report.pdf")]
    let end = try await Self.send(drag: drag, urls, on: try #require(await streams.next()))
    #expect(end == .landed(FileLanding(outcome: .saved, name: "report.pdf")))
    #expect(delivered.all == [[URL(filePath: "/in/report.pdf")]])
    #expect(fake.events.all.isEmpty)
    await reports.until { reports.last??.stage == .placed(placement) }
  }

  @Test("a drag placed only in part tells the other Mac it wasn't saved, and says how much was placed")
  func dragPlacedInPart() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing()
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: session)
    defer { close() }
    let items = [try #require(DragItem(.file, named: "report.pdf")), try #require(DragItem(.file, named: "movie.mov"))]
    let drag = try #require(DragOffered(id: 2, items: items))
    let placement = try #require(DragPlacement(folder: "Projects", first: "report.pdf", placed: 1, asked: 2))
    let delivery = DragDelivery(deliver: { _ in placement }, failed: {})
    fetches.fetch(drag: drag, from: session, delivery: delivery)
    let urls = [URL(filePath: "/d/report.pdf"), URL(filePath: "/d/movie.mov")]
    let end = try await Self.send(drag: drag, urls, on: try #require(await streams.next()))
    #expect(end == .failed(.couldntWrite))
    await reports.until { reports.last??.stage == .placed(placement) }
  }

  @Test("a cancel once a drag's items came whole, before they are handed over, places nothing and its promises fail")
  func dragCancelledBeforeDelivery() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing()
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    fake.settling.withLock { $0 = { fetches.cancel() } }
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: session)
    defer { close() }
    let item = try #require(DragItem(.folder, named: "d"))
    let drag = try #require(DragOffered(id: 2, items: [item]))
    let failed = Told<Bool>()
    let delivery = DragDelivery(
      deliver: { _ in
        Issue.record("a cancelled drag was placed")
        return nil
      },
      failed: { failed.record(true) }
    )
    fetches.fetch(drag: drag, from: session, delivery: delivery)
    let end = try await Self.send(drag: drag, [URL(filePath: "/d")], on: try #require(await streams.next()))
    #expect(end == .failed(.cancelled))
    await failed.until { failed.all == [true] }
    await reports.until { Self.ended(reports) != nil }
    #expect(Self.ended(reports) == .failed(.cancelled))
  }

  @Test("a drag whose items at the top aren't the ones offered is a bad entry, and its promises fail")
  func dragNotAsOffered() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: { _ in })
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: session)
    defer { close() }
    let first = try #require(DragItem(.file, named: "report.pdf"))
    let second = try #require(DragItem(.file, named: "notes"))
    let drag = try #require(DragOffered(id: 2, items: [first, second]))
    let failed = Told<Bool>()
    let delivery = DragDelivery(
      deliver: { _ in
        Issue.record("a drag not as offered was placed")
        return nil
      },
      failed: { failed.record(true) }
    )
    fetches.fetch(drag: drag, from: session, delivery: delivery)
    let urls = [URL(filePath: "/d/report.pdf"), URL(filePath: "/d/movie.mov")]
    let end = try await Self.send(drag: drag, urls, on: try #require(await streams.next()))
    #expect(end == .failed(.badEntry))
    await failed.until { failed.all == [true] }
  }

  @Test("a newer drag fails the one waiting, and so do leaving, a new session, and a session that ended")
  func dragsWaiting() async throws {
    let fake = FakeBringing()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: { _ in })
    let session = fetches.begin()
    let item = try #require(DragItem(.file, named: "report.pdf"))
    let failed = Recorder<Int>()
    func delivery(_ number: Int) -> DragDelivery {
      DragDelivery(deliver: { _ in nil }, failed: { failed.record(number) })
    }
    fetches.fetch(drag: try #require(DragOffered(id: 1, items: [item])), from: session, delivery: delivery(1))
    fetches.fetch(drag: try #require(DragOffered(id: 2, items: [item])), from: session, delivery: delivery(2))
    #expect(failed.all == [1])
    fetches.leave()
    #expect(failed.all == [1, 2])
    fetches.fetch(drag: try #require(DragOffered(id: 3, items: [item])), from: session, delivery: delivery(3))
    _ = fetches.begin()
    #expect(failed.all == [1, 2, 3])
    fetches.fetch(drag: try #require(DragOffered(id: 4, items: [item])), from: session, delivery: delivery(4))
    #expect(failed.all == [1, 2, 3, 4])
  }
}
