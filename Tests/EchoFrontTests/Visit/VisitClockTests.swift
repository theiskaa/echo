import EchoLink
import EchoTestSupport
import EchoUI
import EchoViewer
import EchoWire
import Testing

@testable import EchoFront

/// What a visit makes of the viewer's waits on the visit's own clock.
@MainActor
struct VisitClockTests {
  // The visits' waits, which pass only as a test moves it.
  private let clock = ManualClock()
  private let homeKey = KeyHash.sample("Home")
  private let studioKey = KeyHash.sample("Studio")

  private var studio: PairedMac {
    PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
  }

  @Test("a visit's session waits on its clock, so a Mac gone silent pauses the picture only as that clock moves")
  func sessionOnTheVisitsClock() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.welcome()
    await eventually { visit.shown?.letIn == true }
    // The moment before Connecting shows and the time it may take, then the session's own waits.
    await eventually { clock.sleeping == 2 + ManualClock.sessionWaits }
    #expect(visit.shown?.chrome.status == ViewerWords.connectingState)
    // No probe is answered: two seconds of the visit's clock are two of silence, more than a picture stays live for.
    clock.advance(by: .seconds(2))
    await eventually { visit.shown?.chrome.status == ViewerWords.reconnectingState }
    visit.disconnect()
  }
}
