import EchoLink
import EchoModel
import EchoTestClock
import EchoTestSupport
import EchoWire
import Testing

@testable import EchoFront

/// A switch between watching and controlling published through the front's own transaction, as an iPhone or iPad
/// animates it, through a whole visit to a Mac played on the other end of a link in memory.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct VisitSwitchingTests {
  // What the front's transaction saw: the mode shown as it began and as the body it was given returned.
  @MainActor
  private final class Seen {
    weak var visit: Visit?
    var modes: [(before: ViewerMode?, after: ViewerMode?)] = []
  }

  private let clock = ManualClock()
  private let homeKey = KeyHash.sample("Home")
  private let studioKey = KeyHash.sample("Studio")

  @Test(
    "a switch between watching and controlling is published inside the front's transaction, once and at once",
    .enabled(if: Frame.pictureDecodes)
  )
  func publishedInside() async throws {
    let studio = PairedMac(name: "Studio", address: "Studio.local", key: studioKey, mayConnectHere: false)
    let (link, mac, close) = Link.memoryPair(viewer: homeKey, host: studioKey)
    defer { close() }
    let front = try await RecordedFront.home(paired: [studio], dials: [.success(link)])
    front.facts.here = .iPad
    let seen = Seen()
    front.switching = { body in
      let before = seen.visit?.shown?.chrome.chosen
      body()
      seen.modes.append((before, seen.visit?.shown?.chrome.chosen))
    }
    let visit = Visit(front: front.front, clock: clock)
    seen.visit = visit
    visit.connect(to: "Studio.local", called: "Studio", expecting: studioKey)
    try await mac.welcome()
    try await mac.startPicture()
    try await mac.video.send(.picture())
    await untilObserved { visit.shown?.chrome.hasPicture == true }
    #expect(visit.shown?.chrome.chosen == .watching)
    #expect(seen.modes.isEmpty)
    visit.send(.control)
    #expect(visit.shown?.chrome.chosen == .controlling)
    #expect(seen.modes.map(\.before) == [.watching])
    #expect(seen.modes.map(\.after) == [.controlling])
    visit.send(.control)
    visit.toggleStats()
    #expect(seen.modes.count == 1)
    visit.send(.watch)
    #expect(seen.modes.map(\.after) == [.controlling, .watching])
    visit.disconnect()
  }
}
