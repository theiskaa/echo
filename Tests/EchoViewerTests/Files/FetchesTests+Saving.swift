import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoViewer

// Files fetched to a device that saves them in a folder for the Mac they came from, as an iPhone or iPad does.
extension FetchesTests {
  @Test("files saved whole where their folder can't be told for sure are saved still, and the other Mac hears so")
  func savedWhereUnsure() async throws {
    let (viewer, host, close) = Link.memoryPair(viewer: keys.viewer, host: keys.host)
    let fake = FakeBringing(alone: .picture)
    fake.placeKnown.withLock { $0 = false }
    let reports = Told<FetchReport?>()
    let fetches = Fetches(bringing: fake.bringing, pause: ManualClock.never, elapsed: { .zero }, report: reports.record)
    var streams = host.fileStreams()
      .makeAsyncIterator()
    let session = fetches.begin()
    // Cancelled and waited for as the test ends, however it ends, once the link is closed.
    async let _: Void = fetches.serve(viewer, as: session)
    defer { close() }
    let offered = try Self.offered(["/d/report.pdf"])
    fetches.letGo(since: 0)
    fetches.offer(offered, from: session, writes: true)
    fetches.bring(since: 0)
    let end = try await Self.send(offered, on: try #require(await streams.next()))
    #expect(end == .landed(FileLanding(outcome: .saved, name: "report.pdf")))
    await reports.until { reports.last??.isOver == true }
    #expect(reports.last??.stage == .saved([], saved: 1, of: 1))
  }
}
