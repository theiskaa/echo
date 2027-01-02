import EchoTestClock
import EchoTestSupport
import EchoViewer
import EchoWire
import Synchronization
import Testing

@testable import EchoFront
@testable import EchoLink

/// A visit that connects again after its link went: where it dials the Mac.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitReconnectTests {
  // The visits' waits, which pass only as a test moves it.
  private let clock = ManualClock()

  @Test(
    "a Mac whose link drops is dialled first where it was reached, and after a pause where it was asked",
    arguments: [false, true]
  )
  func dialsWhereReached(paused: Bool) async throws {
    let (link, mac, drop) = RecordedFront.studioPair()
    defer { drop() }
    let links = Mutex([link])
    let dialled = Told<String>()
    let studio = RecordedFront.studio.key
    let (identity, store) = try await RecordedFront.identityAndStore(paired: [RecordedFront.studio])
    try await store.keepRoutes(
      [try #require(TailnetRoute(.ipv4, bytes: [100, 101, 102, 103]))],
      for: RecordedFront.studio.key
    )
    // Away from its network, the Mac answers only at its route.
    let front = RecordedFront(identity: identity, store: store) { address, name, _, key, _ throws(LinkError) in
      #expect(key == studio)
      dialled.record(address)
      guard address == "100.101.102.103", let link = links.withLock({ $0.popLast() }) else {
        throw .unreachable(name)
      }
      return link
    }
    let visit = front.openStudio(on: clock)
    await clock.until(asleep: LinkDialer.headStart)
    clock.advance(by: LinkDialer.headStart)
    try await mac.welcome()
    await eventually { visit.state.isLetIn }
    if paused {
      let drained = visit.pause()
      await clock.passLastCopy(beside: ManualClock.sessionWaits)
      await drained?.value
      visit.resume()
    } else {
      drop()
    }
    await dialled.until { dialled.all.count == 3 }
    #expect(dialled.all == ["Studio.local", "100.101.102.103", paused ? "Studio.local" : "100.101.102.103"])
    visit.disconnect()
  }
}
