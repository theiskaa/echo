import EchoLink
import EchoTestSupport
import EchoWire
import Foundation
import Testing

@testable import EchoViewer

// Files fetched to a device that saves them in a folder for the Mac they came from, as an iPhone or iPad does.
extension FetchesTests {
  @Test("files saved whole where their folder can't be told for sure are saved still, and the other Mac hears so")
  func savedWhereUnsure() async throws {
    let (fake, reports, fetches) = Self.receiving(alone: .picture)
    fake.placeKnown.withLock { $0 = false }
    try await serving(fetches) { session, nextStream in
      let offered = try Self.offered(["/d/report.pdf"])
      fetches.letGo(since: 0)
      fetches.offer(offered, from: session, writes: true)
      fetches.bring(since: 0)
      let end = try await Self.send(offered, on: try #require(await nextStream()))
      #expect(end == .landed(FileLanding(outcome: .saved, name: "report.pdf")))
      await reports.until { reports.last??.isOver == true }
      #expect(reports.last??.stage == .saved([], saved: 1, of: 1))
    }
  }
}
