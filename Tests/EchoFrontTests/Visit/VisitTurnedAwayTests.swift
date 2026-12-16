import EchoLink
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoFront

/// What a visit says when the Mac ends its link before welcoming this one.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitTurnedAwayTests {
  // The visits' waits, which pass only as a test moves it.
  private let clock = ManualClock()
  private let homeKey = KeyHash.sample("Home")
  private let studioKey = KeyHash.sample("Studio")

  @Test("a paired Mac that ends the link before its welcome, as one closing for an update, is out of reach, never a no")
  func pairedEndsBeforeWelcome() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try #require(await mac.saysHello())
    close()
    await eventually { visit.shown?.ended == true }
    #expect(visit.shown?.chrome.message?.title == ViewerWords.cantReach("Studio"))
  }

  @Test("a Mac not paired here that ends the link before its welcome is out of reach too, as nobody there said no")
  func unknownEndsBeforeWelcome() async throws {
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    let front = try await RecordedFront.home(paired: [], dials: [.success(link)])
    let visit = Visit(front: front.front, clock: clock)
    visit.connect(to: "Studio.local", called: "Studio", expecting: nil)
    try #require(await mac.saysHello())
    close()
    await eventually { visit.shown?.ended == true }
    #expect(visit.shown?.chrome.message?.title == ViewerWords.cantReach("Studio"))
  }
}
